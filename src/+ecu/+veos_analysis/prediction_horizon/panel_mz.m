function p = panel_mz(d)
%PANEL_MZ Prepare the Yaw moment [kN m] recording/prediction panel.
p = panel_data("mz", "Yaw moment [kN m]", "Mz", ...
    d.Signals.cmd_Mz_Nm/1000, d.Horizon.U(3,:,:)/1000, d, "input");
end
