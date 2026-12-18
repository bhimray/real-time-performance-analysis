function makeInfo = rtwmakecfg_gate_load()
%RTWMAKECFG_GATE_LOAD Register the fixed-work load C body for DSRT.
folder = fileparts(mfilename('fullpath'));
makeInfo.includePath = {folder};
makeInfo.sourcePath = {folder};
makeInfo.sources = {'gate_memory_load.c'};
makeInfo.linkLibsObjs = {};
assert(exist('dsrt_addfiles','file')~=0,'ecu:s4:LoadDSRT', ...
    'Load-model dependency registration requires dSPACE DSRT.');
dsrt_addfiles({fullfile(folder,'gate_memory_load.h')},'FileType','HeaderFile');
end
