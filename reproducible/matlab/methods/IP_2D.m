function [mse, nlpd, coverage, width, timeSec, pred] = IP_2D(Xtrain, ytrain, Xtest, ytrue, nvdArg, control)
%IP_2D gpstuff monotone GP for the 2D crash/mixing experiment.
%
% The primary path mirrors the original IP_real_2D.m script: inputs are the
% fixed [0,1]^2 coordinates, the response is kept on the physical scale, and
% gp_monotonic is called directly with a decreasing derivative constraint on
% the second coordinate. A stabilized fallback is kept for numerical failures.
if nargin < 5 || isempty(nvdArg), nvdArg = -2; end
if nargin < 6 || isempty(control), control = struct(); end

Xtrain = double(Xtrain);
ytrain = double(ytrain(:));
Xtest = double(Xtest);
ytrue = double(ytrue(:));

try
    [mu, varPred, timeSec] = predict_strict(Xtrain, ytrain, Xtest, nvdArg, control);
catch ME
    warning('IP_2D:StrictFallback', ...
        'Original-style gp_monotonic failed; using stabilized fallback: %s', ME.message);
    [mu, varPred, timeSec] = predict_stabilized(Xtrain, ytrain, Xtest, ytrue, nvdArg, control);
end

mu = mu(:);
varPred = max(varPred(:), 1e-12);
sd = sqrt(varPred);
lo = mu - 1.96 .* sd;
hi = mu + 1.96 .* sd;

mse = mean((mu - ytrue).^2);
nlpd = mean(0.5 .* ((ytrue - mu) ./ sd).^2 + log(sd) + 0.5 .* log(2 * pi), 'omitnan');
coverage = mean((ytrue >= lo) & (ytrue <= hi));
width = mean(hi - lo);

pred = struct('x1', Xtest(:, 1), ...
              'x2', Xtest(:, 2), ...
              'mean', mu, ...
              'var', varPred, ...
              'lo', lo, ...
              'hi', hi, ...
              'y_true', ytrue);
end

function [mu, varPred, timeSec] = predict_strict(Xtrain, ytrain, Xtest, nvdArg, control)
    if isfield(control, 'lengthScale')
        lengthScale = control.lengthScale;
    else
        lengthScale = [0.2 0.2];
    end
    if isfield(control, 'magnSigma2')
        magnSigma2 = control.magnSigma2;
    else
        magnSigma2 = 1.0;
    end
    if isfield(control, 'likSigma2')
        likSigma2 = control.likSigma2;
    else
        likSigma2 = 0.5 ^ 2;
    end
    if isfield(control, 'jitterSigma2')
        jitterSigma2 = control.jitterSigma2;
    else
        jitterSigma2 = 1e-9;
    end
    if isfield(control, 'maxIter')
        maxIter = control.maxIter;
    else
        maxIter = 100;
    end

    gpcf = gpcf_sexp('lengthScale', lengthScale, 'magnSigma2', magnSigma2);
    lik = lik_gaussian('sigma2', likSigma2);
    gp = gp_set('cf', gpcf, 'lik', lik, 'jitterSigma2', jitterSigma2);
    if isfield(gp, 'deriv'), gp = rmfield(gp, 'deriv'); end

    opt = optimset('TolX', 1e-1, 'TolFun', 1e-1, ...
                   'Display', 'off', 'MaxIter', maxIter);
    gp = gp_monotonic(gp, Xtrain, ytrain, ...
        'nvd', nvdArg, ...
        'optimize', 'on', ...
        'opt', opt, ...
        'optimf', @fminscg);

    t0 = tic;
    [mu, varPred] = gp_pred(gp, Xtrain, ytrain, Xtest);
    timeSec = toc(t0);
end

function [mu, varPred, timeSec] = predict_stabilized(Xtrain, ytrain, Xtest, ytrue, nvdArg, control)
    if ~isfield(control, 'nv'), control.nv = []; end
    if ~isfield(control, 'nu'), control.nu = 1e-2; end
    if ~isfield(control, 'optimize'), control.optimize = 'on'; end
    if ~isfield(control, 'maxIter'), control.maxIter = 100; end

    mx = mean(Xtrain, 1);
    sx = std(Xtrain, 0, 1);
    sx(sx == 0) = 1;
    Xz = (Xtrain - mx) ./ sx;
    Xtz = (Xtest - mx) ./ sx;

    my = mean(ytrain);
    sy = std(ytrain);
    if sy == 0, sy = 1; end
    yz = (ytrain - my) ./ sy;
    ytruez = (ytrue - my) ./ sy;

    gpcf = gpcf_sexp();
    lik = lik_gaussian();
    gp0 = gp_set('cf', gpcf, 'lik', lik, 'jitterSigma2', 1e-5);
    if isfield(gp0, 'deriv'), gp0 = rmfield(gp0, 'deriv'); end

    if isempty(control.nv)
        nv = max(1, floor(size(Xtrain, 1) / 8));
    else
        nv = control.nv;
    end
    opt = optimset('TolX', 1e-4, 'TolFun', 1e-4, ...
                   'Display', 'off', 'MaxIter', control.maxIter);

    gp1 = gp_monotonic(gp0, Xz, yz, ...
        'nvd', nvdArg, 'nu', control.nu, 'nv', nv, 'init', 'sample', ...
        'force', false, 'optimize', 'off', 'opt', opt, 'optimf', @fminscg);

    try
        if strcmpi(control.optimize, 'on')
            gpUse = gp_monotonic(gp1, Xz, yz, ...
                'nvd', nvdArg, 'nu', control.nu, 'nv', nv, 'init', 'sample', ...
                'force', false, 'optimize', 'on', 'opt', opt, 'optimf', @fminscg);
        else
            gpUse = gp1;
        end
    catch ME
        warning('IP_2D:OptimizationFallback', ...
            'Optimization unstable; falling back to non-optimized monotonic GP: %s', ME.message);
        gpUse = gp1;
    end

    t0 = tic;
    [muZ, varZ] = gp_pred(gpUse, Xz, yz, Xtz, 'yt', ytruez);
    timeSec = toc(t0);
    mu = muZ(:) .* sy + my;
    varPred = varZ(:) .* (sy ^ 2);
end
