function [mse, nlpd, coverage, width, time_elapsed, pred] = IP(x, y, xt, y_true, nvd_arg, control)
%IP Monotone GP using the original gpstuff-style 1D call.
%
% This version first tries the original strict gpstuff call on the original
% scale. If that fails numerically, it falls back to the stabilized wrapper
% used for difficult real-data folds.

    tic;
    setrandstream(0);

    if nargin < 5 || isempty(nvd_arg)
        nvd_arg = 1;
    end
    if nargin < 6 || isempty(control)
        control = struct();
    end
    if ~isfield(control, 'observation_uq')
        control.observation_uq = false;
    end

    x = double(x);
    y = double(y(:));
    xt = double(xt);
    y_true = double(y_true(:));

    try
        [Eft, Varft, noise_var] = predict_strict(x, y, xt, y_true, nvd_arg);
    catch ME
        warning('Strict gp_monotonic failed; using stabilized fallback: %s', ME.message);
        [Eft, Varft, noise_var] = predict_stabilized(x, y, xt, y_true, nvd_arg);
    end
    Eft = Eft(:);
    Varft = max(Varft(:), 1e-12);
    if control.observation_uq
        center = Eft;
        pred_var = Varft + max(noise_var, 0);
    else
        center = Eft;
        pred_var = Varft;
    end

    mse = mean((Eft - y_true).^2);
    sd_pred = sqrt(pred_var);
    z_pred = (y_true - center) ./ sd_pred;
    nlpd = mean(0.5 .* z_pred.^2 + log(sd_pred) + 0.5 * log(2 * pi), 'omitnan');
    ci_lo = center - 1.96 .* sd_pred;
    ci_hi = center + 1.96 .* sd_pred;
    coverage = mean((y_true >= ci_lo) & (y_true <= ci_hi));
    width = mean(ci_hi - ci_lo);

    time_elapsed = toc;

    pred = struct('x', xt(:), ...
                  'mean', Eft, ...
                  'var', pred_var, ...
                  'latent_var', Varft, ...
                  'observation_var', Varft + max(noise_var, 0), ...
                  'lo', ci_lo, ...
                  'hi', ci_hi, ...
                  'y_true', y_true);
end

function [Eft, Varft, noise_var] = predict_strict(x, y, xt, y_true, nvd_arg)
    gpcf = gpcf_sexp();
    lik = lik_gaussian();
    gp = gp_set('cf', gpcf, 'lik', lik, 'jitterSigma2', 1e-9);
    if isfield(gp, 'deriv')
        gp = rmfield(gp, 'deriv');
    end

    opt = optimset('TolX', 1e-4, 'TolFun', 1e-4, 'Display', 'off');
    gp = gp_monotonic(gp, x, y, ...
        'nvd', nvd_arg, ...
        'optimize', 'on', ...
        'opt', opt, ...
        'optimf', @fminscg);

    [Eft, Varft] = gp_pred(gp, x, y, xt, 'yt', y_true);
    noise_var = gaussian_noise_var(gp);
end

function [Eft, Varft, noise_var] = predict_stabilized(x, y, xt, y_true, nvd_arg)
    mx = mean(x, 1);
    sx = std(x, 0, 1);
    sx(sx == 0) = 1;
    xz = (x - mx) ./ sx;
    xtz = (xt - mx) ./ sx;

    my = mean(y);
    sy = std(y);
    if sy == 0
        sy = 1;
    end
    yz = (y - my) ./ sy;
    y_truez = (y_true - my) ./ sy;

    gpcf = gpcf_sexp();
    lik = lik_gaussian();
    gp = gp_set('cf', gpcf, 'lik', lik, 'jitterSigma2', 1e-5);
    if isfield(gp, 'deriv')
        gp = rmfield(gp, 'deriv');
    end

    opt = optimset('TolX', 1e-4, 'TolFun', 1e-4, 'Display', 'off');
    nv0 = max(1, floor(size(x, 1) / 8));
    nu0 = 1e-2;

    gp1 = gp_monotonic(gp, xz, yz, ...
        'nvd', nvd_arg, 'nu', nu0, 'nv', nv0, 'init', 'sample', ...
        'force', false, 'optimize', 'off', 'opt', opt, 'optimf', @fminscg);

    try
        gp_use = gp_monotonic(gp1, xz, yz, ...
            'nvd', nvd_arg, 'nu', nu0, 'nv', nv0, 'init', 'sample', ...
            'force', false, 'optimize', 'on', 'opt', opt, 'optimf', @fminscg);
    catch
        gp_use = gp1;
    end

    [Eftz, Varftz] = gp_pred(gp_use, xz, yz, xtz, 'yt', y_truez);
    Eft = Eftz .* sy + my;
    Varft = Varftz .* (sy ^ 2);
    noise_var = gaussian_noise_var(gp_use) .* (sy ^ 2);
end

function noise_var = gaussian_noise_var(gp)
    noise_var = 0;
    if isfield(gp, 'lik')
        if isfield(gp.lik, 'sigma2')
            noise_var = gp.lik.sigma2;
        elseif isfield(gp.lik, 'liks') && ~isempty(gp.lik.liks)
            for j = 1:numel(gp.lik.liks)
                lik_j = gp.lik.liks{j};
                if isfield(lik_j, 'type') && strcmpi(lik_j.type, 'Gaussian') && isfield(lik_j, 'sigma2')
                    noise_var = lik_j.sigma2;
                    return;
                end
            end
        end
    end
end
