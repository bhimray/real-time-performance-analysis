function config = loadStudyConfig(source)
    %LOADSTUDYCONFIG Accept explicit archived config, JSON manifest or saved config MAT.
    if isstruct(source)
        config=source;
    else

        assert(strlength(string(source))>0 && isfile(source), ...
            'ecu:s3b:ConfigSource','Supply a matching archived configuration or manifest.');

        [~,~,extension]=fileparts(source);
        if strcmpi(extension,'.json')
            saved=jsondecode(fileread(source));
        else
            saved=load(source,'config');
        end

        assert(isfield(saved,'config'),'ecu:s3b:ConfigSource','Source must contain config.');

        config=saved.config;
    end

    assert(isscalar(config) && all(isfield(config,{'nx','nu','np','N'})) && ...
        config.nx==5 && config.nu==3 && config.np==19 && config.N==40, ...
        'ecu:s3b:ConfigLayout','This recorded-input layout requires the five-state N=40 configuration.');
end
