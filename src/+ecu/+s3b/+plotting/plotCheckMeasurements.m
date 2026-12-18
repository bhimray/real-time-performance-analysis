function result = plotCheckMeasurements(measurement, options)
    %PLOTCHECKMEASUREMENTS Plot explicitly selected measured columns without recomputing analysis or saving figures.
    arguments
        measurement table
        options.XColumn (1,1) string
        options.YColumn (1,1) string
        options.Visible (1,1) string {mustBeMember(options.Visible,["on","off"])} = "on"
    end

    assert(all(ismember([options.XColumn, options.YColumn], string(measurement.Properties.VariableNames))), ...
        'ecu:s3b:PlotColumns', 'Select existing numeric measurement columns.');

    result = figure('Visible', options.Visible, 'Name', 'S3b check measurements');
    plot(measurement.(options.XColumn), measurement.(options.YColumn), '.-');
    xlabel(options.XColumn, 'Interpreter', 'none');
    ylabel(options.YColumn, 'Interpreter', 'none');
    grid on;
end
