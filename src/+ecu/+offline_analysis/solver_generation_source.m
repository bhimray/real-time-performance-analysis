function source = solver_generation_source(source, baselineOnly, ignoreQp200Path)
%SOLVER_GENERATION_SOURCE Compare the applicable create_solver generation path.
% Exclude cache loading; for baseline only, exclude opt-in fallback additions.
% Everything else, including baseline profile settings/build code, remains.
% Missing/ambiguous markers return missing so compatibility fails closed.
arguments
    source (1,1) string
    baselineOnly (1,1) logical = false
    ignoreQp200Path (1,1) logical = false
end
source = replace(source, sprintf('\r\n'), newline);
% Only the baseline comparison excludes the two opt-in fallback additions.
% Fallback settings retain them and track apply_reference_fallback separately.
sections = strings(1,0);
if baselineOnly
    sections = ["CACHE","OPTIONS"];
end
if ignoreQp200Path
    sections = ["QP200 PATH",sections];
end
for section = sections
    first = "% BEGIN OPTIONAL FALLBACK " + section + newline;
    last = "% END OPTIONAL FALLBACK " + section + newline;
    a = strfind(source,first);
    b = strfind(source,last);
    if isempty(a) && isempty(b)
        continue
    end
    if numel(a) ~= 1 || numel(b) ~= 1 || a >= b
        source = string(missing);
        return
    end
    source = extractBefore(source,a) + extractAfter(source,b+strlength(last)-1);
end
startMarker = "% Reuse the compiled solver when the completed build is available.";
endMarker = "% Build using the standard controller model.";
startIndex = strfind(source, startMarker);
endIndex = strfind(source, endMarker);
if numel(startIndex) ~= 1 || numel(endIndex) ~= 1 || startIndex >= endIndex
    source = string(missing);
    return
end
source = extractBefore(source, startIndex) + ...
    "% Cache loading is checked separately." + newline + ...
    extractAfter(source, endIndex - 1);
end
