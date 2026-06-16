function data = draw_convex_dataset(funcName, runId, n, nTest, sigma, seed)
%DRAW_CONVEX_DATASET Generate one Section 3.3 simulation dataset.
if nargin < 3 || isempty(n)
    if strcmp(funcName, 'cosh'), n = 60; else, n = 50; end
end
if nargin < 4 || isempty(nTest), nTest = 100; end
if nargin < 5 || isempty(sigma)
    if strcmp(funcName, 'cosh'), sigma = 0.2; else, sigma = 0.3; end
end
if nargin < 6 || isempty(seed), seed = 42; end

rng(seed + runId - 1, 'twister');
f = convex_function(funcName);
x = draw_convex_x(n);
y = f(x) + sigma * randn(numel(x), 1);
xt = linspace(-10, 10, nTest)';

data = struct();
data.x = x;
data.y = y;
data.xt = xt;
data.y_true = f(xt);
data.func = f;
end

function x = draw_convex_x(n)
xr = [-10, 10];
edgeK = min(4, floor(n / 5));
nCore = n - 2 * max(edgeK, 0);
xEdgeL = xr(1) + (mean(xr) - xr(1)) * rand(edgeK, 1);
xEdgeR = mean(xr) + (xr(2) - mean(xr)) * rand(edgeK, 1);
breaks = linspace(xr(1), xr(2), nCore + 1);
xCore = zeros(nCore, 1);
for i = 1:nCore
    xCore(i) = breaks(i) + (breaks(i + 1) - breaks(i)) * rand(1);
end
x = sort([xEdgeL; xCore; xEdgeR]);
nRep = max(0, floor(0.10 * numel(x)));
if nRep > 0
    idx = randperm(numel(x), nRep);
    x = sort([x; x(idx); x(idx)]);
end
end

function f = convex_function(funcName)
switch char(funcName)
    case 'cosh'
        f = @(x) (1 / 1050) * cosh(x) - 0.55;
    case 'parabola'
        f = @(x) 5 * (x / 25).^2 - 2;
    case 'stepwise_convex'
        f = @(x) (x < -5) .* (-x - 5) + (x >= -5 & x <= 5) .* 0 + ...
                 (x > 5) .* (x - 5);
    otherwise
        error('Unknown convex function: %s', funcName);
end
end
