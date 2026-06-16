function result = run_section3_3_matlab_methods(nRuns, functionNames, methods, datasetSource, sectionId)
%RUN_MATLAB_METHODS Run MATLAB CGP convex method for Section 3.3.
if nargin < 1 || isempty(nRuns), nRuns = 25; end
if nargin < 2 || isempty(functionNames)
    functionNames = {'cosh', 'parabola', 'stepwise_convex'};
end
if nargin < 3 || isempty(methods)
    methods = {'CGP'};
end
if nargin < 4 || isempty(datasetSource), datasetSource = 'generated'; end
if nargin < 5 || isempty(sectionId), sectionId = "section3_3_convex_1d_matlab"; end
datasetSource = char(string(datasetSource));

setup_repro_paths('CGP');
oldVisibility = get(0, 'DefaultFigureVisible');
set(0, 'DefaultFigureVisible', 'off');
cleanupObj = onCleanup(@() set(0, 'DefaultFigureVisible', oldVisibility));

section = string(sectionId);
runs = table();
predictions = table();

for f = 1:numel(functionNames)
    funcName = string(functionNames{f});
    for runId = 1:nRuns
        if strcmpi(datasetSource, 'original')
            data = read_original_1d_dataset(funcName, runId);
        else
            data = draw_convex_dataset(funcName, runId);
        end

        if any(strcmp(methods, 'CGP'))
            [mse, nlpd, coverage, width, timeSec, pred] = ...
                CGP_convex(data.x, data.y, data.xt, data.y_true);
            close all;
            runs = append_table(runs, matlab_metric_row(section, funcName, runId, ...
                "CGP", mse, nlpd, coverage, width, timeSec, "gibbs_truncated_curvature"));
            predictions = append_table(predictions, prediction_table(section, funcName, ...
                runId, "CGP", pred, "gibbs_truncated_curvature"));
        end

        fprintf('%s run %02d/%02d done\n', funcName, runId, nRuns);
    end
end

write_matlab_outputs(section, runs, predictions);
result = struct('runs', runs, 'predictions', predictions);
end

function out = prediction_table(section, funcName, runId, method, pred, uqType)
out = table( ...
    repmat(string(section), numel(pred.mean), 1), ...
    repmat(string(funcName), numel(pred.mean), 1), ...
    repmat(runId, numel(pred.mean), 1), ...
    repmat(string(method), numel(pred.mean), 1), ...
    pred.x(:), pred.y_true(:), pred.mean(:), pred.lo(:), pred.hi(:), ...
    repmat(string(uqType), numel(pred.mean), 1), ...
    'VariableNames', {'section', 'func', 'run', 'method', ...
                      'x', 'y_true', 'mean', 'lo', 'hi', 'UQ'} ...
);
end

function out = append_table(out, row)
if isempty(out)
    out = row;
else
    out = [out; row]; %#ok<AGROW>
end
end
