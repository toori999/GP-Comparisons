function data = draw_crash_2d_dataset(runId, nTrain, nTestPerEdge, sigma, seed)
%DRAW_CRASH_2D_DATASET Generate the Section 3.4 crash/mixing simulation.
if nargin < 2 || isempty(nTrain), nTrain = 30; end
if nargin < 3 || isempty(nTestPerEdge), nTestPerEdge = 4; end
if nargin < 4 || isempty(sigma), sigma = 0; end
if nargin < 5 || isempty(seed), seed = 42; end

rng(seed + runId - 1, 'twister');

y2Min = 6.0; y2Max = 8.5;
y3Min = 0.0; y3Max = 3.0;
f = @(y2, y3) 2.5 + 0.1 .* (y2 - 7.25) - ...
    4 ./ (1 + exp(-(((20 / 3) .* y3 - 10) + 4)));

toUnit = @(y2, y3) [(y2 - y2Min) ./ (y2Max - y2Min), ...
                    (y3 - y3Min) ./ (y3Max - y3Min)];
toCgp = @(y2, y3) [(y2 - y2Min) ./ (y2Max - y2Min), ...
                   1 - (y3 - y3Min) ./ (y3Max - y3Min)];

y2Train = y2Min + (y2Max - y2Min) .* rand(nTrain, 1);
y3Train = 0.5 + (2.5 - 0.5) .* rand(nTrain, 1);
zTrueTrain = f(y2Train, y3Train);
zTrain = zTrueTrain + sigma .* randn(nTrain, 1);

nTest = 2 * nTestPerEdge;
y2Test = y2Min + (y2Max - y2Min) .* rand(nTest, 1);
y3Test = [ ...
    y3Min + (0.5 - y3Min) .* rand(nTestPerEdge, 1); ...
    2.5 + (y3Max - 2.5) .* rand(nTestPerEdge, 1) ...
];
zTrueTest = f(y2Test, y3Test);

data = struct();
data.y2_train = y2Train;
data.y3_train = y3Train;
data.y_train = zTrain;
data.z_true_train = zTrueTrain;
data.y2_test = y2Test;
data.y3_test = y3Test;
data.y_true = zTrueTest;
data.X_unit_train = toUnit(y2Train, y3Train);
data.X_unit_test = toUnit(y2Test, y3Test);
data.X_cgp_train = toCgp(y2Train, y3Train);
data.X_cgp_test = toCgp(y2Test, y3Test);
data.func = f;
end
