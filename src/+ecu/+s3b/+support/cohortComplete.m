function result = cohortComplete(evidence, perFamily)
    %COHORTCOMPLETE Validate explicit selected cohorts or the original four-family contract.
    result = false;
    if ~all(isfield(evidence, {'Metadata','Seed'})) || ...
            ~istable(evidence.Metadata) || ~isscalar(evidence.Seed) || ...
            ~isfinite(evidence.Seed)
        return
    end
    m = evidence.Metadata;
    if ~all(ismember({'RecordId','Family'}, m.Properties.VariableNames))
        return
    end
    if isfield(evidence,'Cohort')
        c = evidence.Cohort;
        if ~isstruct(c) || ~isscalar(c) || ~all(isfield(c,{'Mode','Families','RecordIds'})) || ...
                string(c.Mode) ~= "selected_records"
            return
        end
        expected = string(c.RecordIds(:));
        families = string(c.Families(:));
        actualIds = string(m.RecordId(:));
        actualFamilies = string(m.Family(:));
        result = ~isempty(expected) && ~isempty(families) && ...
            numel(unique(expected)) == numel(expected) && numel(unique(families)) == numel(families) && ...
            all(strlength(expected) > 0) && all(strlength(families) > 0) && ...
            numel(actualIds) == numel(expected) && numel(unique(actualIds)) == numel(actualIds) && ...
            all(ismember(actualIds,expected)) && all(ismember(actualFamilies,families)) && ...
            all(ismember(families,actualFamilies));
        return
    end
    result = height(m) == 4 * perFamily && ...
        numel(unique(string(m.RecordId))) == height(m);
    for family = ["F1","F2","F3","F4"]
        result = result && nnz(string(m.Family) == family) == perFamily;
    end
end
