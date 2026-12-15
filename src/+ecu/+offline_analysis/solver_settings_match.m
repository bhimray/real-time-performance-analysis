function [matches, reason] = solver_settings_match(previous, current)
%SOLVER_SETTINGS_MATCH Compare named solver settings without loading a solver.
% V1 records may contain additional runtime files. Every current generation
% dependency must still exist in the saved record and have matching source.
% Inputs are saved/current scalar structs; outputs are logical and reason text.
matches = false;
reason = "The solver settings record is incomplete or unsupported.";
required = {'Format', 'Configuration', 'Environment', 'SourceFiles', 'SourceText'};
if ~isstruct(previous) || ~isscalar(previous) || ...
        ~isstruct(current) || ~isscalar(current) || ...
        ~all(isfield(previous, required)) || ~all(isfield(current, required))
    return
end
formats = ["named_solver_settings_v1", "named_solver_settings_v2"];
if ~isstring(previous.Format) || ~isscalar(previous.Format) || ...
        ~isstring(current.Format) || ~isscalar(current.Format) || ...
        ~ismember(previous.Format, formats) || ~ismember(current.Format, formats)
    return
end
if ~isequaln(previous.Configuration, current.Configuration)
    reason = "The solver configuration changed.";
    return
end
if ~isequaln(previous.Environment, current.Environment)
    reason = "The solver toolchain/environment changed.";
    return
end
if ~isstring(previous.SourceFiles) || ~isstring(previous.SourceText) || ...
        ~isstring(current.SourceFiles) || ~isstring(current.SourceText)
    return
end
oldFiles = previous.SourceFiles(:);
newFiles = current.SourceFiles(:);
oldText = previous.SourceText(:);
newText = current.SourceText(:);
if isempty(newFiles) || numel(oldFiles) ~= numel(oldText) || ...
        numel(newFiles) ~= numel(newText) || ...
        any(ismissing([oldFiles; newFiles; oldText; newText])) || ...
        numel(unique(oldFiles)) ~= numel(oldFiles) || ...
        numel(unique(newFiles)) ~= numel(newFiles)
    return
end
for index = 1:numel(newFiles)
    oldIndex = find(oldFiles == newFiles(index));
    if isempty(oldIndex)
        reason = "The build record lacks generation source: " + newFiles(index);
        return
    end
    savedSource = oldText(oldIndex);
    currentSource = newText(index);
    if newFiles(index) == "src/+ecu/+offline_analysis/create_solver.m"
        baselineOnly = ~isfield(current.Configuration,'offline_reference_fallback');
        ignoreQp200Path = baselineOnly || ...
            string(current.Configuration.offline_reference_fallback) ~= "funnel_robust_qp200";
        savedSource = ecu.offline_analysis.solver_generation_source( ...
            savedSource, baselineOnly, ignoreQp200Path);
        currentSource = ecu.offline_analysis.solver_generation_source( ...
            currentSource, baselineOnly, ignoreQp200Path);
    end
    if ismissing(savedSource) || ismissing(currentSource) || savedSource ~= currentSource
        reason = "Generation source changed: " + newFiles(index);
        return
    end
end
matches = true;
reason = "";
end
