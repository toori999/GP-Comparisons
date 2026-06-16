function data = read_original_1d_dataset(funcName, runId)
%READ_ORIGINAL_1D_DATASET Load the fixed CSV datasets from the original code.
origRoot = getenv('GP_COMPARISON_ORIGINAL_DATA_ROOT');
if isempty(origRoot)
    origRoot = fullfile(fileparts(repro_root()), 'external', 'original-data');
end
funcName = char(string(funcName));

switch funcName
    case 'sine'
        dataDir = 'datasets_sine';
    case 'sigmoid'
        dataDir = 'datasets_sigmoid';
    case 'stepwise_monotone'
        dataDir = 'datasets_stepwise_monotone';
    case 'cosh'
        dataDir = 'datasets_cosh';
    case 'parabola'
        dataDir = 'datasets_parabola';
    case 'stepwise_convex'
        dataDir = 'datasets_stepwise_convex';
    otherwise
        error('No original 1D dataset is mapped for %s.', funcName);
end

trainPath = fullfile(origRoot, dataDir, sprintf('train_run%02d.csv', runId));
testPath = fullfile(origRoot, dataDir, 'test_grid.csv');
train = readtable(trainPath);
test = readtable(testPath);

data = struct();
data.x = double(train.x);
data.y = double(train.y);
data.xt = double(test.xt);
data.y_true = double(test.y_true);
end
