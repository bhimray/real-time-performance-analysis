function result = instrumentCertificate(checks, options)
%INSTRUMENTCERTIFICATE Report observed results and provenance separately for a cohort.
arguments
    checks = struct([])
    options.OutputFolder (1,1) string = ""
    options.Scope (1,1) string = "Explicitly supplied evidence; no automatic freeze."
    options.Recordings (:,1) string = strings(0,1)
end
ids = ["01","02","03","04","05","06","07","08","09","10","11","12","13"].';
rows = table( ...
    ids, ...
    repmat("unverified",13,1), ...
    repmat("unverified",13,1), ...
    zeros(13,1), ...
    strings(13,1), ...
    strings(13,1), ...
    'VariableNames', ...
    {'Check','ObservedStatus','Status','Reports','Measurements','Reason'});
details = strings(0,1);
for row = 1:13
    wanted = ids(row);
    if ids(row) == "12"
        wanted = ["12a","12b"];
    end
    matching = struct([]);
    if ~isempty(checks)
        matching = checks(ismember(string({checks.CheckId}),wanted));
    end
    rows.Reports(row) = numel(matching);
    if isempty(matching)
        rows.Reason(row) = "No saved report found; not run or evidence unavailable.";
        continue
    end
    states = string({matching.Status});
    observed = "unverified";
    if any(states == "failed")
        observed = "failed";
    elseif any(states == "blocked")
        observed = "blocked";
    elseif all(states == "passed")
        observed = "passed";
    end
    rows.ObservedStatus(row) = observed;
    rows.Status(row) = observed;
    coverage = all(ismember(wanted,string({matching.CheckId})));
    scientific = true;
    summaries = strings(numel(matching),1);
    for index = 1:numel(matching)
        item = matching(index);
        p = item.Provenance;
        valid = all(isfield(p,{'Kind','InputFiles','BuildIdentity'}));
        if valid
            valid = string(p.Kind) == "recorded" && ~isempty(p.InputFiles) && ...
                all(isfile(string(p.InputFiles))) && strlength(string(p.BuildIdentity)) > 0;
        end
        if isfield(item,'ScopeVerified')
            valid = valid && item.ScopeVerified;
        end
        scientific = scientific && valid;
        summaries(index) = ecu.s3b.reporting.summarizeCheckReport(item);
        file = "not supplied";
        if isfield(item,'ReportFile')
            file = replace(string(item.ReportFile),'\','/');
        end
        label = "";
        if isfield(item,'Recording')
            label = string(item.Recording)+" "+string(item.Start);
        end
        details(end+1) = "### "+item.CheckId+" - "+strtrim(label)+newline+ ...
            "Saved status: **"+item.Status+"**. Provenance gate: "+string(valid)+"."+newline+newline+ ...
            summaries(index)+newline+newline+string(item.Reason)+newline+newline+ ...
            "[Saved report](<"+file+">)"+newline; %#ok<AGROW>
    end
    if isfield(matching,'Start')
        for subcheck = wanted
            part = matching(string({matching.CheckId}) == subcheck);
            if ismember(subcheck,["01","03","04","08","09","12a","12b","13"])
                coverage = coverage && all(ismember(["warm","cold"],string({part.Start})));
            elseif subcheck == "11" && ~isempty(options.Recordings)
                coverage = coverage && all(ismember(options.Recordings,string({part.Recording})));
            elseif subcheck == "02" && ~isempty(options.Recordings)
                for recording = options.Recordings.'
                    found = part(string({part.Recording}) == recording);
                    coverage = coverage && all(ismember(["warm","cold"],string({found.Start})));
                end
            end
        end
    end
    shown = unique(summaries);
    rows.Measurements(row) = strjoin(shown," / ");
    if strlength(rows.Measurements(row)) > 700
        rows.Measurements(row) = strjoin(shown(1:min(2,numel(shown)))," / ")+ ...
            "; see all "+numel(matching)+" individual observations below.";
    end
    rows.Reason(row) = strjoin(unique(string({matching.Reason}))," / ");
    if ~coverage
        rows.Reason(row) = rows.Reason(row)+" Required subcheck/start/recording coverage is missing.";
    end
    if ~scientific
        rows.Reason(row) = rows.Reason(row)+" Recorded source/build provenance is incomplete or scope is unverified.";
    end
    if observed == "passed" && (~coverage || ~scientific)
        rows.Status(row) = "unverified";
    end
end
lines = ["# S3b instrument certificate - observational one-family report"; ...
    "";options.Scope;""; ...
    "This records saved observations, including failures and missing evidence. It does not freeze a campaign or certify the full four-family assignment pilot."; ...
    "ObservedStatus preserves saved outcomes; Status also applies coverage/provenance gates. Current source hashes do not supply missing historical build identity."; ...
    "";"| Check | Observed | Verification status | Reports | Measurements | Reason |"; ...
    "| --- | --- | --- | ---: | --- | --- |"];
for row = 1:13
    lines(end+1) = "| "+rows.Check(row)+" | "+rows.ObservedStatus(row)+" | "+rows.Status(row)+ ...
        " | "+rows.Reports(row)+" | "+replace(rows.Measurements(row),"|","/")+" | "+ ...
        replace(rows.Reason(row),"|","/")+" |"; %#ok<AGROW>
end
result = ecu.s3b.support.newResult("instrument_certificate",struct(),strings(0,1));
result.Measurements = rows;
result.Status = "inspected";
result.Reason = "Observed one-family results; failures and missing/provenance-limited evidence retained. Not frozen.";
result.Scope = options.Scope;
result.Markdown = strjoin([lines;"";"## Individual saved observations";"";details(:)],newline)+newline;
result = ecu.s3b.support.publish(result,options.OutputFolder);
if strlength(options.OutputFolder) > 0
    file = fullfile(options.OutputFolder,'instrument_certificate.md');
    fid = fopen( ...
        file, ...
        'w', ...
        'n', ...
        'UTF-8');

    assert(fid >= 0,'ecu:s3b:OutputFile','Cannot write certificate.');

    cleanup = onCleanup(@() fclose(fid));
    fprintf(fid,'%s',result.Markdown);
end
end
