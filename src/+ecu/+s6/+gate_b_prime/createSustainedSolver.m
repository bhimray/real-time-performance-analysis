function report = createSustainedSolver()
%CREATESUSTAINEDSOLVER Derive an independent MEX and DSRT source registration.
a = ecu.s4.gate_a.solverVariantInfo("no_iterates");
old = a.ModelName;
name = "eo_gate_sustained_min_target";
folder = fullfile(fileparts(a.Folder), name);
dst = fullfile(folder, 'c_generated_code');
src = a.SourceFolder;
sf = "acados_solver_sfunction_" + name;
reg = "gate_target_registration.json";
raw = fileread(fullfile(src, reg));
r = jsondecode(raw);
assert(strcmp(r.variant,'no_iterates') && strcmp(r.target,'SCALEXIO_LNX64'));
files = [string(r.sources(:)); string(r.headers(:))];
files = unique([files(startsWith(files,src + filesep)); ...
    fullfile(src, [a.SFunction + ".c"; "rtwmakecfg.m"; "make_sfun.m"])]);
assert(all(startsWith(string(r.sources),src + filesep)));
protected = [files; fullfile(src,[reg; a.SFunction + "." + mexext]); ...
    fullfile(ecu.project.root(),'models','components','gateA_target_replay.slx')];
before = hashes(protected);
baseline = load(fullfile(a.Folder,'variant_build_manifest.mat'),'report');
assert(strcmpi(baseline.report.MexSHA256,ecu.io.fileSha256(which(char(a.SFunction)))) && ...
    strcmpi(baseline.report.CompiledSourceSHA256,ecu.io.fileSha256(fullfile(src,a.SFunction+".c"))), ...
    'Gate A wrapper or active MEX differs from its recorded build.');
assert(all(strcmpi(hashes(string(r.dependency_files)),string(r.dependency_sha256))), ...
    'Gate A registration dependencies changed. Review before deriving a new solver.');
if ~isfolder(dst)
    mkdir(dst);
end
% Reject redirected caches and unexpected relative destinations.
assert(strcmpi(char(java.io.File(char(dst)).getCanonicalPath()),char(dst)));
for i = 1:numel(files)
    rel = extractAfter(files(i),strlength(src)+1);
    assert(~contains(rel,"..") && ~startsWith(rel,filesep));
    out = fullfile(dst,replace(rel,old,name));
    code = strrep(fileread(files(i)),char(old),char(name));
    code = strrep(code,upper(char(old)),upper(char(name)));
    if endsWith(out,"make_sfun.m")
        code = strrep(code,'keyboard','rethrow(exception);');
    elseif endsWith(out,"acados_solver_" + name + ".c")
        % Keep the generated reset's exact zero capacity without per-hit heap use.
        pattern = 'double\* buffer = calloc\(([A-Z0-9+*]+), sizeof\(double\)\);';
        assert(isscalar(regexp(code,pattern,'start')) && count(code,'free(buffer);') == 1);
        code = regexprep(code,pattern,'double buffer[$1] = {0};');
        code = strrep(code,'free(buffer);','');
    elseif endsWith(out,sf + ".c")
        code = ecu.s6.gate_b_prime.patchSustainedExecution(code);
    end
    if ~isfolder(fileparts(out))
        mkdir(fileparts(out));
    end
    writeFile(out,code);
end
b = jsondecode(strrep(raw,char(old),char(name)));
b.dependency_sha256 = hashes(string(b.dependency_files));
writeFile(fullfile(dst,reg),jsonencode(b,PrettyPrint=true));
assert(all(isfile(string(b.sources))) && all(isfile(string(b.headers))) && ...
    all(isfile(string(b.libraries))) && all(startsWith(string(b.sources),dst + filesep)));
binary = fullfile(dst,sf + "." + mexext);
assert(~mislocked(char(sf)),'Stop the sustained model before rebuilding.');
evalin('base',"clear " + sf);
compiler = compileLocal(dst,a.Folder);
assert(isfile(binary) && isequal(before,hashes(protected)));
addpath(dst);
assert(strcmpi(which(char(sf)),binary));
report = struct('Compiler',compiler,'SFunction',sf,'SourceFolder',dst,'GateAFiles',protected, ...
    'GateASHA256',before,'MexSHA256',ecu.io.fileSha256(binary), ...
    'WrapperSHA256',ecu.io.fileSha256(fullfile(dst,sf+".c")), ...
    'RegistrationSHA256',ecu.io.fileSha256(fullfile(dst,reg)), ...
    'TargetBuildVerified',false);
writeFile(fullfile(folder,'sustained_manifest.json'),jsonencode(report,PrettyPrint=true));
end

function version = compileLocal(dst,base)
cache = fileread(fullfile(base,'c_generated_code','CMakeCache.txt'));
gcc = regexp(cache,'(?m)^CMAKE_C_COMPILER:FILEPATH=([^\r\n]+)','tokens','once');
assert(~isempty(gcc) && isfile(gcc{1}),'Missing frozen host compiler.');
root = fileparts(fileparts(gcc{1}));
prior = getenv('MW_MINGW64_LOC');
pathBefore = getenv('PATH');
restoreCompiler = onCleanup(@() setenv('MW_MINGW64_LOC',prior)); %#ok<NASGU>
restorePath = onCleanup(@() setenv('PATH',pathBefore)); %#ok<NASGU>
tool = ecu.control.select_mingw_compiler(struct('mingw_root',root),'14.2.0');
version = tool.version;
% Use the frozen compiler flags and source order, without interactive debugging.
previous = pwd;
restore = onCleanup(@() cd(previous)); %#ok<NASGU>
cd(dst);
assert(strcmpi(which('make_sfun'),fullfile(dst,'make_sfun.m')));
evalc('make_sfun');
end

function result = hashes(files)
result = strings(size(files));
for k = 1:numel(files)
    result(k) = ecu.io.fileSha256(files(k));
end
end

function writeFile(file,code)
fid = fopen(file,'wb');
assert(fid >= 0,'Cannot write %s',file);
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>
bytes = unicode2native(code,'UTF-8');
assert(fwrite(fid,bytes,'uint8') == numel(bytes));
end
