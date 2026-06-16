function result = run_section4_real_data_matlab(nFolds, methods)
%RUN_SECTION4_REAL_DATA_MATLAB Run MATLAB IP/CGP methods on used-car data.
if nargin < 1 || isempty(nFolds), nFolds = 5; end
if nargin < 2 || isempty(methods), methods = {'IP', 'CGP'}; end

setup_repro_paths('all');
oldVisibility = get(0, 'DefaultFigureVisible');
set(0, 'DefaultFigureVisible', 'off');
cleanupObj = onCleanup(@() set(0, 'DefaultFigureVisible', oldVisibility));

root = repro_root();
dataPath = fullfile(root, 'data', 'real', 'cars-mbart.csv');
if ~exist(dataPath, 'file')
    error('Real-data CSV not found: %s', dataPath);
end

T = readtable(dataPath);
xMiles = -double(T.mileage);
y = log(double(T.price));
x01 = (xMiles - min(xMiles)) ./ (max(xMiles) - min(xMiles));
u01 = 1 - x01;

rng(2025, 'twister');
n = numel(y);
perm = randperm(n);
foldId = zeros(n, 1);
foldId(perm) = mod(0:n-1, nFolds) + 1;

section = "section4_real_data_matlab";
runs = table();
predictions = table();

for fold = 1:nFolds
    isTest = foldId == fold;
    isTrain = ~isTest;

    if any(strcmp(methods, 'IP'))
        try
            [mse, nlpd, coverage, width, timeSec, pred] = ...
                IP(x01(isTrain), y(isTrain), x01(isTest), y(isTest), -1, ...
                    struct('observation_uq', true));
            close all;
            uqType = "virtual_derivative_ep_predictive_with_noise";
            runs = append_table(runs, matlab_metric_row(section, "used_car", fold, ...
                "IP", mse, nlpd, coverage, width, timeSec, uqType));
            predictions = append_table(predictions, prediction_table(section, fold, ...
                "IP", pred, uqType));
        catch ME
            warning('IP fold %d failed: %s', fold, ME.message);
        end
    end

    if any(strcmp(methods, 'CGP'))
        try
            [mse, nlpd, coverage, width, timeSec, pred] = ...
                CGP_monotone(u01(isTrain), y(isTrain), u01(isTest), y(isTest), ...
                    struct('observation_uq', true));
            close all;
            pred.x = 1 - pred.x;
            uqType = "gibbs_truncated_derivative_predictive_with_noise";
            runs = append_table(runs, matlab_metric_row(section, "used_car", fold, ...
                "CGP", mse, nlpd, coverage, width, timeSec, uqType));
            predictions = append_table(predictions, prediction_table(section, fold, ...
                "CGP", pred, uqType));
        catch ME
            warning('CGP fold %d failed: %s', fold, ME.message);
        end
    end

    fprintf('used_car fold %02d/%02d done\n', fold, nFolds);
end

write_matlab_outputs(section, runs, predictions);
if ~isempty(predictions)
    plot_real_data_bands(x01, y, predictions, ...
        fullfile(root, 'outputs', 'figures', 'car_data_bands_matlab.jpg'));
end
result = struct('runs', runs, 'predictions', predictions);
end

function out = prediction_table(section, fold, method, pred, uqType)
out = table( ...
    repmat(string(section), numel(pred.mean), 1), ...
    repmat("used_car", numel(pred.mean), 1), ...
    repmat(fold, numel(pred.mean), 1), ...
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

function plot_real_data_bands(xAll, yAll, preds, outPath)
colors = containers.Map( ...
    {'IP', 'CGP'}, ...
    {[0.1216 0.4667 0.7059], [0.8392 0.1529 0.1569]} ...
);
fig = figure('Visible', 'off', 'Color', 'w');
scatter(xAll, yAll, 10, [0.65 0.65 0.65], 'filled', ...
    'MarkerFaceAlpha', 0.35, 'MarkerEdgeAlpha', 0.20);
hold on;
methods = unique(preds.method, 'stable');
handles = gobjects(numel(methods), 1);
for k = 1:numel(methods)
    method = char(methods(k));
    idx = preds.method == methods(k);
    z = preds(idx, :);
    [xs, order] = sort(z.x);
    col = colors(method);
    fill([xs; flipud(xs)], [z.lo(order); flipud(z.hi(order))], col, ...
        'FaceAlpha', 0.12, 'EdgeColor', 'none');
    handles(k) = plot(xs, z.mean(order), 'LineWidth', 1.8, 'Color', col);
end
xlabel('Normalized mileage');
ylabel('log price');
legend(handles, cellstr(methods), 'Location', 'southwest');
grid on;
box on;
exportgraphics(fig, outPath, 'Resolution', 300);
close(fig);
end
