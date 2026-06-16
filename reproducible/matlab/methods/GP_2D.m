function [mse, nlpd, coverage, width, timeSec, pred] = GP_2D(Xtrain, ytrain, Xtest, ytrue, control)
%GP_2D Plain GP baseline for two-dimensional inputs using GPML.
if nargin < 5 || isempty(control), control = struct(); end
if ~isfield(control, 'maxIter'), control.maxIter = 100; end

Xtrain = double(Xtrain);
ytrain = double(ytrain(:));
Xtest = double(Xtest);
ytrue = double(ytrue(:));

meanfunc = {@meanConst};
covfunc = {@covSEard};
likfunc = @likGauss;

hyp0.mean = 0;
hyp0.cov = [log(0.2); log(0.2); log(1.0)];
hyp0.lik = log(0.5);

hyp = minimize(hyp0, @gp, -control.maxIter, @infExact, ...
    meanfunc, covfunc, likfunc, Xtrain, ytrain);

t0 = tic;
[mu, varPred] = gp(hyp, @infExact, meanfunc, covfunc, likfunc, ...
    Xtrain, ytrain, Xtest);
timeSec = toc(t0);

sd = sqrt(max(varPred(:), 1e-12));
lo = mu(:) - 1.96 .* sd;
hi = mu(:) + 1.96 .* sd;

mse = mean((mu(:) - ytrue).^2);
nlpd = mean(0.5 .* ((ytrue - mu(:)) ./ sd).^2 + log(sd) + 0.5 .* log(2 * pi), 'omitnan');
coverage = mean((ytrue >= lo) & (ytrue <= hi));
width = mean(hi - lo);

pred = struct('x1', Xtest(:, 1), ...
              'x2', Xtest(:, 2), ...
              'mean', mu(:), ...
              'var', varPred(:), ...
              'lo', lo(:), ...
              'hi', hi(:), ...
              'y_true', ytrue(:));
end
