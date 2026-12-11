function configure_initial_conditions(variables,cfg)
if isfinite(cfg.RoadId)
    writeScalar(cfg.RoadIdPath,cfg.RoadId);
end
for i=1:height(cfg.Tuning)
    writeScalar(cfg.Tuning.Path(i),cfg.Tuning.Value(i));
end
    function writeScalar(path,value)
        assert(isfinite(value)&&isscalar(value),'Invalid scalar setting.');
        v=invoke(variables,'FindVariable',char(path));
        assert(~isempty(v)&&logical(get(v,'IsWritable')), ...
            'Not writable: %s',char(path));
        set(v,'ValueConverted',double(value));
    end
end
