function result = run_section3_4_matlab_methods(nRuns, methods, controls, datasetSource, sectionId)
%RUN_SECTION3_4_MATLAB_METHODS Run MATLAB methods for the 2D crash/mixing setup.
if nargin < 1 || isempty(nRuns), nRuns = 1; end
if nargin < 2 || isempty(methods), methods = {'GP', 'IP', 'CGP'}; end
if nargin < 3 || isempty(controls), controls = struct(); end
if nargin < 4 || isempty(datasetSource), datasetSource = 'generated'; end
if nargin < 5 || isempty(sectionId), sectionId = "section3_4_2d_surface_matlab"; end
datasetSource = char(string(datasetSource));

setup_repro_paths('all');
oldVisibility = get(0, 'DefaultFigureVisible');
set(0, 'DefaultFigureVisible', 'off');
cleanupObj = onCleanup(@() set(0, 'DefaultFigureVisible', oldVisibility));

section = string(sectionId);
funcName = "crash_mixing";
runs = table();
predictions = table();

for runId = 1:nRuns
    if strcmpi(datasetSource, 'original')
        data = [];
    else
        data = draw_crash_2d_dataset(runId);
    end

    if any(strcmp(methods, 'GP'))
        data = method_dataset(data, datasetSource, runId);
        control = get_control(controls, 'GP');
        [mse, nlpd, coverage, width, timeSec, pred] = ...
            GP_2D(data.X_unit_train, data.y_train, data.X_unit_test, data.y_true, control);
        runs = append_table(runs, matlab_metric_row(section, funcName, runId, ...
            "GP", mse, nlpd, coverage, width, timeSec, "gp_predictive"));
        predictions = append_table(predictions, prediction_table(section, funcName, ...
            runId, "GP", data, pred, "gp_predictive"));
    end

    if any(strcmp(methods, 'IP'))
        data = method_dataset(data, datasetSource, runId);
        control = get_control(controls, 'IP');
        [mse, nlpd, coverage, width, timeSec, pred] = ...
            IP_2D(data.X_unit_train, data.y_train, data.X_unit_test, data.y_true, -2, control);
        close all;
        runs = append_table(runs, matlab_metric_row(section, funcName, runId, ...
            "IP", mse, nlpd, coverage, width, timeSec, "virtual_derivative_ep"));
        predictions = append_table(predictions, prediction_table(section, funcName, ...
            runId, "IP", data, pred, "virtual_derivative_ep"));
    end

    if any(strcmp(methods, 'CGP'))
        data = method_dataset(data, datasetSource, runId);
        control = get_control(controls, 'CGP');
        [mse, nlpd, coverage, width, timeSec, pred] = ...
            CGP_2D_monotone(data.X_cgp_train, data.y_train, data.X_cgp_test, data.y_true, 2, control);
        runs = append_table(runs, matlab_metric_row(section, funcName, runId, ...
            "CGP", mse, nlpd, coverage, width, timeSec, "gibbs_truncated_derivative"));
        predictions = append_table(predictions, prediction_table(section, funcName, ...
            runId, "CGP", data, pred, "gibbs_truncated_derivative"));
    end

    fprintf('%s run %02d/%02d done\n', funcName, runId, nRuns);
end

write_matlab_outputs(section, runs, predictions);
result = struct('runs', runs, 'predictions', predictions);
end

function control = get_control(controls, name)
if isstruct(controls) && isfield(controls, name)
    control = controls.(name);
else
    control = struct();
end
end

function data = method_dataset(sharedData, datasetSource, runId)
if strcmpi(datasetSource, 'original')
    data = read_original_crash_2d_dataset();
else
    data = sharedData;
end
end

function out = prediction_table(section, funcName, runId, method, data, pred, uqType)
n = numel(pred.mean);
out = table( ...
    repmat(string(section), n, 1), ...
    repmat(string(funcName), n, 1), ...
    repmat(runId, n, 1), ...
    repmat(string(method), n, 1), ...
    data.y2_test(:), data.y3_test(:), pred.x1(:), pred.x2(:), ...
    pred.y_true(:), pred.mean(:), pred.lo(:), pred.hi(:), ...
    repmat(string(uqType), n, 1), ...
    'VariableNames', {'section', 'func', 'run', 'method', ...
                      'y2', 'y3', 'x1', 'x2', ...
                      'y_true', 'mean', 'lo', 'hi', 'UQ'} ...
);
end

function out = append_table(out, row)
if isempty(out)
    out = row;
else
    out = [out; row]; %#ok<AGROW>
end
end
