function figureHandle = plotSample(sample)
%PLOTSAMPLE Inspect incoming initialization and logged final residuals only.
record = sample.Record;
layout = ecu.control.parameter_layout();
figureHandle = figure("Name", sample.Recording + " sample " + record.Index);
tiledlayout(3, 3, "TileSpacing", "compact");
nexttile
plot(record.P(layout.s, :), record.WarmX(1, :), "-o");
hold on
for obstacle = 1:2
    rows = layout.obstacle1;
    if obstacle == 2
        rows = layout.obstacle2;
    end
    geometry = record.P(rows, 1);
    angle = linspace(0, 2*pi, 100);
    plot(geometry(1) + geometry(4)*cos(angle), ...
        geometry(2) + geometry(3)*sin(angle), "--");
end
xlabel("Recorded horizon station (m)");
ylabel("Lateral offset (m)");
title("Incoming path; node-0 obstacles");
grid on
nexttile
ecu.s3b.sample_analysis.plotInitialization( ...
    record.WarmX, "Incoming X guess", ["e", "\psi", "\tilde{v}", "v_y", "\gamma"]);
nexttile
ecu.s3b.sample_analysis.plotInitialization( ...
    record.WarmU, "Incoming U guess", ["F_x", "F_y", "M_z"]);
fields = ["sl", "su", "pi", "lam"];
labels = ["slackInit lower", "slackInit upper", "piInit", "lamInit"];
for fieldIndex = 1:numel(fields)
    nexttile
    values = [];
    if isfield(record, "InitialIterate") && ...
            isstruct(record.InitialIterate) && ...
            isfield(record.InitialIterate, fields(fieldIndex))
        values = record.InitialIterate.(fields(fieldIndex));
    end
    symbols = strings(0, 1);
    if fields(fieldIndex) == "pi"
        symbols = ["\pi_e", "\pi_\psi", "\pi_{\tilde{v}}", "\pi_{v_y}", "\pi_\gamma"];
    elseif fields(fieldIndex) == "sl" || fields(fieldIndex) == "su"
        symbols = ["s_{v_y}", "s_\gamma", "s_e", "s_{o_1}", "s_{o_2}"];
    end
    ecu.s3b.sample_analysis.plotInitialization(values, labels(fieldIndex), symbols);
end
nexttile
if isfield(record, "RecordedResiduals") && ~isempty(record.RecordedResiduals)
    ecu.offline_analysis.plot_residual_history( ...
        gca, record.RecordedResiduals, record.RecordedStatus);
else
    axis off
    text(0.05, 0.5, "Final residuals not recorded");
end
nexttile
axis off
reason = string(sample.Reason.Reason);
text(0, 0.9, sprintf('Sample %d | native %.9f s\nStatus %g | SQP iterations %g\nReason: %s\nCold dual/slack baseline: zero', ...
    record.Index, record.Time_s, record.RecordedStatus, ...
    record.RecordedIterations, reason), "Interpreter", "none");
text(0, 0.53, { ...
    'Symbols', ...
    '$e$: lateral error [m]; $\psi$: heading error [rad]', ...
    '$\tilde{v}$: speed error [m/s]; $v_y$: lateral speed [m/s]', ...
    '$\gamma$: yaw rate [rad/s]', ...
    '$F_x,F_y$: longitudinal/lateral force [N]; $M_z$: yaw moment [Nm]', ...
    '$s$: slack guess; $o_1,o_2$: obstacle constraints', ...
    '$\pi$: dynamics multiplier, indexed by state', ...
    '$\lambda_i$: inequality multiplier, recorded packed row $i$', ...
    'Lower/upper slack panels use the same constraint order.', ...
    '$\lambda$ packing differs at stage 0; row $i$ is not one fixed constraint.'}, ...
    "Interpreter", "latex", "FontSize", 9, "VerticalAlignment", "top");
sgtitle(sample.Recording + " | recorded sample inspection", "Interpreter", "none");
end
