function status = solverCacheStatus(config)
    %SOLVERCACHESTATUS Inspect existing online build files without loading or building a solver.
    folder=fullfile(fileparts(ecu.project.root()),'ECUControl','offline','replay');
    recordFile=fullfile(folder,'offline_build.mat');
    status=struct('Folder',string(folder),'BuildRecordExists',isfile(recordFile), ...
        'JsonExists',isfile(fullfile(folder,'ocp.json')), ...
        'WrapperMexCount',numel(dir(fullfile(folder,'mex_interface',['*.' mexext]))), ...
        'ConfigMatches',false,'BuildName',"replay",'SettingsRecordExists',false, ...
        'Note',"Cache presence is not capture equivalence; the factory compares solver settings, relevant source text and toolchain on execution.");
    if status.BuildRecordExists
        saved=load(recordFile);
        status.ConfigMatches=isfield(saved,'config') && isequaln(saved.config,config);
        status.SettingsRecordExists=isfield(saved,'buildSettings');
    end
end
