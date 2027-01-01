function run_plot_coupling(options)
%RUN_PLOT_COUPLING Export saved-data figures without any acados dependency.
arguments
    options struct = s5_config()
end
runS5("plot",options);
end
