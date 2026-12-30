function report = buildMemoryLoad(options)
%BUILDMEMORYLOAD Compile the PC load MEX and register its target C dependencies.
arguments
    options.AllowBuild (1,1) logical = false
end
root = ecu.project.root();
source = fullfile(root,'scripts','s4','gate_a','target');
folder = fullfile(fileparts(ecu.project.root()),'ECUControl','gate_a','memory_load');
assert(options.AllowBuild,'ecu:s4:LoadBuild','Enable AllowBuild to compile the load interface.');
if ~isfolder(folder)
    mkdir(folder);
end
files = ["gate_memory_load.c","gate_memory_load.h","gate_memory_load_sfun.c"];
for name=files
    copyfile(fullfile(source,name),fullfile(folder,name));
end
hook = fileread(fullfile(source,'rtwmakecfg_gate_load.m'));
hook = strrep(hook,'function makeInfo = rtwmakecfg_gate_load()', ...
    'function makeInfo = rtwmakecfg()');
fid = fopen(fullfile(folder,'rtwmakecfg.m'),'w');
assert(fid>=0,'ecu:s4:LoadWrite','Cannot write load dependency hook.');
cleanupFile = onCleanup(@() fclose(fid));
fprintf(fid,'%s',hook);
clear cleanupFile
assert(~mislocked('gate_memory_load_sfun'),'ecu:s4:LoadLocked','Stop the load model before rebuilding.');
evalin('base','clear gate_memory_load_sfun');
previous = pwd;
cleanupFolder = onCleanup(@() cd(previous));
cd(folder);
mex('-O','gate_memory_load_sfun.c','gate_memory_load.c', ...
    '-output','gate_memory_load_sfun');
clear cleanupFolder
addpath(folder,'-begin');
hashes = strings(size(files));
for index=1:numel(files)
    hashes(index) = ecu.io.fileSha256(fullfile(folder,files(index)));
end
report = struct('Folder',folder,'Sources',files,'SHA256',hashes, ...
    'BufferBytes',64*1024*1024,'SampleTime_s',0.001,'TargetBuildVerified',false);
save(fullfile(folder,'load_build.mat'),'report');
fprintf('Load MEX built. Buffer=64 MiB; task=1 ms. Target build remains unverified.\n');
end
