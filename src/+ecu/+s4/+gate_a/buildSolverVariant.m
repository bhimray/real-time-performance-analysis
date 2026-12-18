function [solver, report] = buildSolverVariant(config, options)
%BUILDSOLVERVARIANT Build/reuse one explicitly identified Gate A variant.
% Windows MEX compilation and Linux dependency registration are separate results.
arguments
    config (1,1) struct
    options.Variant (1,1) string {mustBeMember(options.Variant,["full_iterates","no_iterates"])}
    options.AllowBuild (1,1) logical = false
    options.CompileSFunction (1,1) logical = true
    options.PrepareLinuxRegistration (1,1) logical = true
end
info = ecu.s4.gate_a.solverVariantInfo(options.Variant);
manifestFile = fullfile(info.Folder,'variant_build_manifest.mat');
if options.AllowBuild && isfile(manifestFile)
    previous = load(manifestFile,'report');
    previous.report.VerificationState = "build_in_progress";
    save(manifestFile,'-struct','previous');
end
solver = ecu.s4.gate_a.createTimingSolver(config, ...
    Variant=options.Variant, TargetInterface=true, AllowBuild=options.AllowBuild);
sourceFile = fullfile(info.SourceFolder,info.SFunction + ".c");
ecu.s4.gate_a.patchCap(sourceFile);
text = fileread(sourceFile);
counts = regexp(text,'ssSetNumOutputPorts\(S,\s*(\d+)\)','tokens','once');
assert(~isempty(counts) && str2double(counts{1})==info.OutputCount, ...
    'ecu:s4:VariantPorts','Generated output count disagrees with the variant.');
assert(contains(text,'#define ECU_ITERATE_OUTPUTS 7')==info.StoredIterates && ...
    contains(text,'ocp_nlp_get_from_iterate(')==info.StoredIterates, ...
    'ecu:s4:VariantHistory','Generated trajectory extraction disagrees with the variant.');
sourceHash = ecu.io.fileSha256(sourceFile);
mexFile = fullfile(info.SourceFolder,info.SFunction + "." + mexext);
report = info;
report.VerificationState = "sources_checked";
report.SFunctionSourceSHA256 = sourceHash;
report.SFunctionCompiled = false;
report.LinuxRegistrationPrepared = false;
nativeBuild = load(fullfile(info.Folder,'offline_build.mat'),'buildSettings');
compiledFiles = [dir(fullfile(info.SourceFolder,'**','*.c')); ...
    dir(fullfile(info.SourceFolder,'**','*.h'))];
paths = strings(numel(compiledFiles),1);
hashes = strings(size(paths));
for index=1:numel(compiledFiles)
    paths(index) = fullfile(compiledFiles(index).folder,compiledFiles(index).name);
    hashes(index) = ecu.io.fileSha256(paths(index));
end
compilationInputs = table(paths,hashes,'VariableNames',{'File','SHA256'});
report.CompilationInputs = compilationInputs;
needsCompile = true;
if isfile(manifestFile)
    previous = load(manifestFile,'report');
    needsCompile = ~isfile(mexFile) || ~isfield(previous.report,'CompiledSourceSHA256') || ...
        ~strcmp(previous.report.CompiledSourceSHA256,sourceHash) || ...
        ~isfield(previous.report,'CompilationInputs') || ...
        ~isequaln(previous.report.CompilationInputs,compilationInputs) || ...
        ~isequaln(previous.report.BuildSettings,nativeBuild.buildSettings) || ...
        ~isfield(previous.report,'MexSHA256') || ...
        ~strcmp(previous.report.MexSHA256,ecu.io.fileSha256(mexFile));
end
if options.CompileSFunction
    if needsCompile
        assert(options.AllowBuild,'ecu:s4:VariantMex', ...
            'Matching S-function MEX unavailable; enable AllowBuild explicitly.');
        assert(~mislocked(char(info.SFunction)),'ecu:s4:VariantLocked', ...
            'Variant MEX is locked; stop its models before rebuilding.');
        evalin('base',"clear " + info.SFunction);
        previousFolder = pwd;
        restoreFolder = onCleanup(@() cd(previousFolder));
        cd(info.SourceFolder);
        make_sfun;
        assert(isfile(mexFile),'ecu:s4:VariantMex','S-function compilation failed.');
        clear restoreFolder
    end
    report.SFunctionCompiled = true;
    report.CompiledSourceSHA256 = sourceHash;
    report.MexSHA256 = ecu.io.fileSha256(mexFile);
end
if options.PrepareLinuxRegistration
    report.LinuxRegistrationPrepared = registerLinux(info);
end
record = load(fullfile(info.Folder,'offline_build.mat'));
report.BuildSettings = record.buildSettings;
report.Configuration = record.config;
report.VerificationState = "build_complete_numerical_validation_pending";
report.SourceManifest = table(string(sourceFile),string(sourceHash), ...
    'VariableNames',{'File','SHA256'});
save(manifestFile,'report','-v7.3');
if report.SFunctionCompiled
    report.BuildId = info.Variant + "_" + extractBefore(string(report.MexSHA256),17);
    save(manifestFile,'report','-v7.3');
end
jsonReport = rmfield(report,{'BuildSettings','Configuration','SourceManifest','CompilationInputs'});
writeJson(fullfile(info.Folder,'variant_build_manifest.json'),jsonReport);
fprintf('\nGate variant: %s | outputs: %d | store_iterates: %d\n', ...
    info.Variant,info.OutputCount,info.StoredIterates);
fprintf('S-function: %s\nCache: %s\n',info.SFunction,info.Folder);
end

function ready = registerLinux(info)
% Reuse existing Linux library/header provenance, never ordinary solver sources.
root = ecu.project.root();
base = jsondecode(fileread(fullfile(root,'buildSCALEXIO','registration_manifest.json')));
assert(strcmp(base.target,'SCALEXIO_LNX64') && numel(base.libraries)==3 && ...
    all(endsWith(string(base.libraries),'.a')), ...
    'ecu:s4:VariantLinux','Expected three SCALEXIO Linux archives.');
makeText = fileread(fullfile(info.SourceFolder,'make_sfun.m'));
section = regexp(makeText,'SOURCES\s*=\s*\{([\s\S]*?)\};','tokens','once');
assert(~isempty(section),'ecu:s4:VariantSources','Cannot identify generated sources.');
items = regexp(section{1},'''([^'']+\.c)''','tokens');
sources = strings(0,1);
for index=1:numel(items)
    if ~contains(items{index}{1},'sfunction')
        sources(end+1,1) = fullfile(info.SourceFolder,items{index}{1}); %#ok<AGROW>
    end
end
headers = string(base.headers(:));
destinations = string(base.header_destinations(:));
keep = ~contains(replace(headers,'\','/'),'/c_generated_code/');
headers = headers(keep);
destinations = destinations(keep);
extra = dir(fullfile(info.SourceFolder,'**','*.h'));
for index=1:numel(extra)
    headers(end+1,1) = fullfile(extra(index).folder,extra(index).name); %#ok<AGROW>
    destination = erase(string(extra(index).folder),string(info.SourceFolder));
    destinations(end+1,1) = regexprep(replace(destination,'\','/'),'^/+|/+$',''); %#ok<AGROW>
end
includes = string(base.include_dirs(:));
includes = includes(~contains(replace(includes,'\','/'),'/c_generated_code'));
includes = unique([includes;string(info.SourceFolder);string(fileparts(sources))]);
libraries = string(base.libraries(:));
assert(all(isfile([sources;headers;libraries])) && all(isfolder(includes)), ...
    'ecu:s4:VariantDependencies','A registered target dependency is missing.');
registration = struct('target','SCALEXIO_LNX64','variant',info.Variant, ...
    'sources',sources,'headers',headers,'header_destinations',destinations, ...
    'libraries',libraries,'include_dirs',includes);
files = [sources;headers;libraries];
hashes = strings(size(files));
for index=1:numel(files)
    hashes(index) = ecu.io.fileSha256(files(index));
end
registration.dependency_files = files;
registration.dependency_sha256 = hashes;
writeJson(fullfile(info.SourceFolder,'gate_target_registration.json'),registration);
hook = fileread(fullfile(root,'scripts','s4','gate_a','target','rtwmakecfg_gate_a.m'));
hook = strrep(hook,'function makeInfo = rtwmakecfg_gate_a()', ...
    'function makeInfo = rtwmakecfg()');
writeText(fullfile(info.SourceFolder,'rtwmakecfg.m'),hook);
ready = true;
end

function writeJson(file, value)
writeText(file,jsonencode(value,PrettyPrint=true));
end

function writeText(file, text)
fid = fopen(file,'w');
assert(fid>=0,'ecu:s4:VariantWrite','Cannot write %s.',file);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'%s\n',text);
end
