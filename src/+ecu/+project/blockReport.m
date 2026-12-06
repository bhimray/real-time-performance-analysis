function run = blockReport(block)
    %BLOCKREPORT Save an explicit capability report for an unimplemented study block.
    % Inventory is discoverability evidence, never completion or target certification.
    arguments
        block (1,1) string
    end
    run = ecu.io.runDirectory(block, "capability-report");
    inventory = inventoryResults();
    writetable(inventory, fullfile(run,"tables","data-inventory.csv"));
    report = struct('block',block,'status',"not_implemented", ...
        'requirement',"docs/references/requirements.md", ...
        'baseline',"docs/references/implementation-baseline-and-deviations.md", ...
        'message',"No verified end-to-end runner for this assignment block exists yet. " + ...
        "Historical outputs are indexed separately; they do not certify block completion.");
    ecu.simulation.write_json(fullfile(run,"reports","capability.json"),report);
    fprintf('%s: not implemented; capability report: %s\n', block, run);
end
