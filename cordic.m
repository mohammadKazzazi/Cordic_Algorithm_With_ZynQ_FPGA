%% Improved CORDIC Algorithm for atan Calculation
clear; clc;

% Parameters Configuration
params = struct( ...
    'numIterations', 12, ...
    'numTestVectors', 50, ...
    'wordLength', 16, ...
    'fractionLength', 14, ...
    'outputDir', 'C:\Users\kazza\Documents\VLSI\HW2' ...
);

% Constants
a_values = [0.78515625, 0.4638671875, 0.2451171875, 0.12451171875, ...
            0.0625, 0.03125, 0.015625, 0.0078125, ...
            0.00390625, 0.001953125, 0.0009765625, 0.00048828125];
a = fi(a_values, 1, params.wordLength, params.fractionLength);

% Directory Setup
prepareDirectory(params.outputDir);

% Generate Test Vectors
[xin, yin] = generateTestVectors(params.numTestVectors);

% Perform CORDIC Calculations
[phase_cordic, phase_builtin] = performCORDICCalculations(xin, yin, a, params);

% Calculate Error Metrics
calculateAndDisplayErrorMetrics(phase_cordic, phase_builtin);

% Read Verilog Output and Compare
phase_verilog = readVerilogOutput(fullfile(params.outputDir, 'cordic_output_hex.txt'), params.numTestVectors);
compareWithVerilogOutput(phase_cordic, phase_verilog, params.numTestVectors);

%% Helper Functions

% Prepare Output Directory
function prepareDirectory(outputDir)
    if ~exist(outputDir, 'dir')
        mkdir(outputDir);
    end
end

% Perform CORDIC Calculations
function [phase_cordic, phase_builtin] = performCORDICCalculations(xin, yin, a, params)
    % File Setup
    fileID1 = fopen(fullfile(params.outputDir, 'yin.txt'), 'w');
    fileID2 = fopen(fullfile(params.outputDir, 'xin.txt'), 'w');
    output_file = fopen(fullfile(params.outputDir, 'cordic_output_hex.txt'), 'w');
    
    % Initialize
    phase_cordic = zeros(params.numTestVectors, 1);
    phase_builtin = zeros(params.numTestVectors, 1);

    tic;
    for j = 1:params.numTestVectors
        % Input Scaling
        xi = fi(xin(j), 1, 12, 4);
        yi = fi(yin(j), 1, 12, 4);
        
        % Write Inputs
        fprintf(fileID1, '%s\n', yi.hex);
        fprintf(fileID2, '%s\n', xi.hex);
        
        % CORDIC atan Calculation
        phase = computeCORDICAtan(xi, yi, a, params.numIterations);
        phase_cordic(j) = double(phase);
        
        % Built-in atan Calculation
        phase_builtin(j) = atan(double(yin(j))/double(xin(j)));
        
        % Write Output
        fprintf(output_file, '%s\n', phase.hex);
    end
    toc;
    
    % Close Files
    fclose(fileID1);
    fclose(fileID2);
    fclose(output_file);
end

% Calculate and Display Error Metrics
function calculateAndDisplayErrorMetrics(phase_cordic, phase_builtin)
    error = phase_cordic - phase_builtin;
    metrics = struct( ...
        'max_error', max(abs(error)), ...
        'rmse', sqrt(mean(error.^2)), ...
        'mae', mean(abs(error)) ...
    );
    
    fprintf('Maximum Error: %e radians\n', metrics.max_error);
    fprintf('RMSE: %e radians\n', metrics.rmse);
    fprintf('MAE: %e radians\n', metrics.mae);
    
    % Plot Comparison and Error Analysis
    plotResults(phase_cordic, phase_builtin, error);
end

% Plot Results
function plotResults(phase_cordic, phase_builtin, error)
    % Plot CORDIC vs Built-in atan
    figure;
    plot(1:length(phase_cordic), phase_cordic, 'bo-', 'LineWidth', 1.5);
    hold on;
    plot(1:length(phase_builtin), phase_builtin, 'r*--', 'LineWidth', 1.5);
    grid on;
    legend('CORDIC atan', 'Built-in atan');
    title('CORDIC vs Built-in atan');

    % Plot Error
    figure;
    plot(1:length(error), error, 'k.-', 'LineWidth', 1.5);
    grid on;
    title('Error between CORDIC and Built-in atan');
    
    % Histogram of Error
    figure;
    histogram(error, 10);
    grid on;
    title('Histogram of Error');
end

% Read and Compare Verilog Output
function phase_verilog = readVerilogOutput(filepath, numTestVectors)
    fileID_verilog = fopen(filepath, 'r');
    phase_verilog_hex = textscan(fileID_verilog, '%s');
    fclose(fileID_verilog);
    
    phase_verilog = zeros(numTestVectors, 1);
    for j = 1:numTestVectors
        hex_str = phase_verilog_hex{1}{j};
        phase_fixed = fi(0, 1, 16, 14);
        phase_fixed.hex = hex_str;
        phase_verilog(j) = double(phase_fixed);
    end
end

function compareWithVerilogOutput(phase_cordic, phase_verilog, numTestVectors)
    shifted_phase_cordic = [NaN; phase_cordic(1:end-1)];
    error_verilog = phase_verilog - phase_cordic;

    figure;
    plot(1:numTestVectors, shifted_phase_cordic, 'bo-', 'LineWidth', 1.5);
    hold on;
    plot(1:numTestVectors, phase_verilog, 'g*--', 'LineWidth', 1.5);
    grid on;
    legend('Shifted CORDIC atan', 'Verilog atan');
    title('Verilog vs Shifted CORDIC');

    figure;
    plot(1:numTestVectors, error_verilog, 'k.-', 'LineWidth', 1.5);
    grid on;
    title('Error between Verilog and CORDIC atan');
    
    figure;
    histogram(error_verilog, 10);
    grid on;
    title('Histogram of Verilog vs CORDIC Error');
end

% CORDIC atan Computation Function
function phase = computeCORDICAtan(xi, yi, a, numIterations)
    x = fi(xi, 1, 18, 8);
    y = fi(yi, 1, 18, 8);
    phi = fi(0, 1, 16, 14);

    for i = 1:numIterations
        x_shift = bitsra(x, i-1);
        y_shift = bitsra(y, i-1);

        if y < 0
            x = x - y_shift;
            y = y + x_shift;
            phi = phi - a(i);
        else
            x = x + y_shift;
            y = y - x_shift;
            phi = phi + a(i);
        end
    end
    phase = phi;
end

% Generate Random Test Vectors
function [xin, yin] = generateTestVectors(numTestVectors)
    x_range = [1, 50];
    y_range = [-50, 50];
    xin = randi(x_range, numTestVectors, 1);
    yin = randi(y_range, numTestVectors, 1);
    assert(all(xin ~= 0), 'Xin contains zero values, may cause division by zero.');
end
