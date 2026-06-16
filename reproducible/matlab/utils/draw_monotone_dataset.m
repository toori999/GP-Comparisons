function data = draw_monotone_dataset(funcName, runId, n, nTest, sigma, seed)
%DRAW_MONOTONE_DATASET Generate one Section 3.2 simulation dataset.
if nargin < 3 || isempty(n), n = 50; end
if nargin < 4 || isempty(nTest), nTest = 100; end
if nargin < 5 || isempty(sigma), sigma = 0.5; end
if nargin < 6 || isempty(seed), seed = 2025; end

rng(seed + runId - 1, 'twister');
f = monotone_function(funcName);
x = 20 * rand(n, 1);
y = f(x) + sigma * randn(n, 1);
xt = linspace(0, 20, nTest)';

data = struct();
data.x = x;
data.y = y;
data.xt = xt;
data.y_true = f(xt);
data.func = f;
end

function f = monotone_function(funcName)
switch char(funcName)
    case 'sine'
        f = @(x) x + sin(x - 10);
    case 'sigmoid'
        f = @(x) 4 ./ (1 + exp(-(x - 10) ./ 2 + 4));
    case 'stepwise_monotone'
        f = @(x) (x < 5) .* x + (x >= 5 & x <= 15) .* 5 + (x > 15) .* (x - 10);
    otherwise
        error('Unknown monotone function: %s', funcName);
end
end
