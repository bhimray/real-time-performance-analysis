function p = panel_fy(d)
%PANEL_FY Prepare the Lateral force [kN] recording/prediction panel.
p = panel_data("fy", "Lateral force [kN]", "Fy", ...
    d.Signals.cmd_Fy_N/1000, d.Horizon.U(2,:,:)/1000, d, "input");
end
