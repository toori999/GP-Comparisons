function [mse, nlpd, coverage, width, timeSec, pred] = CGP_2D_monotone(Xtrain, ytrain, Xtest, ytrue, constrainedDim, control)
%CGP_2D_MONOTONE Two-dimensional CGP with monotonicity in one input.
if nargin < 5 || isempty(constrainedDim), constrainedDim = 2; end
if nargin < 6 || isempty(control), control = struct(); end
if ~isfield(control, 'maxIter'), control.maxIter = 100; end
if ~isfield(control, 'grid1'), control.grid1 = 6; end
if ~isfield(control, 'grid2'), control.grid2 = 40; end
if ~isfield(control, 'grid1Bounds'), control.grid1Bounds = [0, 1]; end
if ~isfield(control, 'grid2Bounds'), control.grid2Bounds = [0, 1]; end
if ~isfield(control, 'M'), control.M = 10000; end
if ~isfield(control, 'burnin'), control.burnin = floor(control.M / 2); end

Xtrain = double(Xtrain);
ytrain = double(ytrain(:));
Xtest = double(Xtest);
ytrue = double(ytrue(:));

meanfunc = {@meanConst};
covfunc = {@covSEard};
likfunc = {@likGauss};

hyp0.mean = 0;
hyp0.cov = [log(0.2); log(0.2); log(1.0)];
hyp0.lik = log(0.5);

hyp = minimize(hyp0, @gp, -control.maxIter, @infExact, ...
    meanfunc, covfunc, likfunc, Xtrain, ytrain);

g1 = linspace(control.grid1Bounds(1), control.grid1Bounds(2), control.grid1);
g2 = linspace(control.grid2Bounds(1), control.grid2Bounds(2), control.grid2);
[c1, c2] = meshgrid(g1, g2);
candidate = unique([c1(:), c2(:)], 'rows');

t0 = tic;
support = CGP_BS_2D(hyp, ytrain, Xtrain, candidate, constrainedDim);
[mu, varPred, ciLo, ciHi] = Gibbs_CGP_2D_mean(hyp, ytrain, Xtrain, Xtest, support, constrainedDim, ...
                                  control.M, control.burnin);
timeSec = toc(t0);

sd = sqrt(max(varPred(:), 1e-12));
if exist('ciLo', 'var') && ~isempty(ciLo)
    lo = ciLo(:);
    hi = ciHi(:);
else
    lo = mu(:) - 1.96 .* sd;
    hi = mu(:) + 1.96 .* sd;
end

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
              'y_true', ytrue(:), ...
              'support', support);
end

function [mu_hat, var_pt, ci_lo, ci_hi] = Gibbs_CGP_2D_mean(hyp_sol, X, y, yt, yt_s, dj, M, burnin)
if nargin < 7 || isempty(M), M = 4000; end
if nargin < 8 || isempty(burnin), burnin = floor(M / 2); end

n = size(y, 1);
nstar = size(yt, 1);
m = size(yt_s, 1);

[K_yy, Kd_yys, Kdd_ys, Kd_ysy] = covSEard_GP(hyp_sol.cov, y, yt_s, dj);
L_ys = jitterchol(Kdd_ys);

mean_dX = (L_ys' \ (L_ys \ Kd_ysy))';
cov_dX = K_yy - mean_dX * Kd_ysy;
L_dX = jitterchol(cov_dX);

[K_ytyt, Kd_ytys, ~, Kd_ysyt] = covSEard_GP(hyp_sol.cov, yt, yt_s, dj);
K_yyt = covSEardS(hyp_sol.cov, y, yt);

Sigma_11 = [K_yy, K_yyt; K_yyt', K_ytyt];
Sigma_12 = [Kd_yys; Kd_ytys];
Sigma_21 = [Kd_ysy, Kd_ysyt];

v_ys = L_ys \ Sigma_21;
Lambda = Sigma_11 - v_ys' * v_ys;

Lambda_11 = Lambda(1:n, 1:n);
Lambda_12 = Lambda(1:n, n+1:n+nstar);
Lambda_21 = Lambda(n+1:n+nstar, 1:n);
Lambda_22 = Lambda(n+1:n+nstar, n+1:n+nstar);

L_Lb = jitterchol(Lambda_11);
v_Lb = L_Lb \ Lambda_12;
Lambda_sig = Lambda_22 - v_Lb' * v_Lb;
Lambda_sig = (Lambda_sig + Lambda_sig') / 2;
L_sig = jitterchol(Lambda_sig);

R = jitterchol(Kdd_ys);
Q = R' \ (R \ eye(m));
Q = (Q + Q') / 2;

nsamp = 0;
sum_mu = zeros(nstar, 1);
draws = zeros(nstar, max(M - burnin, 1));
draw_stream = RandStream('mt19937ar', 'Seed', 7919);
mu_lam = hyp_sol.mean * ones(n + nstar, 1);
Zd = zeros(m, 1);
Zd_p = max(Zd, 0);

for k = 2:M
    for i = 1:m
        Qi_i = Q(i, i);
        Qi_rest = Q(i, :);
        Qi_rest(i) = [];

        if i > 1 && i < m
            z_rest = [Zd(1:i-1); Zd(i+1:m)];
            z_restp = [Zd_p(1:i-1); Zd_p(i+1:m)];
        elseif i == 1
            z_rest = Zd(2:m);
            z_restp = Zd_p(2:m);
        else
            z_rest = Zd(1:m-1);
            z_restp = Zd_p(1:m-1);
        end

        mu_i = -(Qi_rest / Qi_i) * z_rest;
        nu_i = 1 / Qi_i;
        nu_sqrt = sqrt(nu_i);

        temp_a = mean_dX(:, i);
        if i == 1
            temp_A = mean_dX(:, 2:m);
        elseif i == m
            temp_A = mean_dX(:, 1:m-1);
        else
            temp_A = [mean_dX(:, 1:i-1), mean_dX(:, i+1:m)];
        end

        v_dX = L_dX \ temp_a;
        temp_th1 = (X - hyp_sol.mean) - temp_A * z_restp;
        alpha_dX = L_dX' \ (L_dX \ temp_th1);

        temp_th = temp_a' * alpha_dX + mu_i * (1 / nu_i);
        temp_dt1 = (1 / nu_i) + (v_dX' * v_dX);
        temp_dt = 1 / temp_dt1;

        theta_i = temp_dt * temp_th;
        delta_i = sqrt(temp_dt);

        temp_ks = normcdf(0, mu_i, nu_sqrt);
        temp_qx = 1 - normcdf(0, theta_i, delta_i);
        temp_const = temp_qx * sqrt(delta_i / nu_sqrt) * ...
            exp(-mu_i^2 / (2 * nu_i) + theta_i^2 / (2 * temp_dt));

        q_const = temp_const / (temp_ks + temp_const);
        if isinf(temp_const), q_const = 1; end
        if isnan(q_const), q_const = 0.5; end
        if temp_ks == 0 && temp_const == 0
            temp_ks = 1e-6;
            q_const = temp_const / (temp_ks + temp_const);
        end

        if rand < q_const
            u = temp_ks * rand(1);
            Zd(i) = norminv(u, mu_i, nu_sqrt);
            Zd_p(i) = 0;
        else
            u = 1 - (temp_qx - temp_qx * rand(1));
            Zd(i) = norminv(u, theta_i, delta_i);
            Zd_p(i) = Zd(i);
        end
    end

    alpha_K3 = L_ys' \ (L_ys \ Zd_p);
    MU = mu_lam + Sigma_12 * alpha_K3;
    mu_z = MU(n+1:n+nstar);
    mu_x = MU(1:n);
    Z_mu = mu_z + Lambda_21 * (L_Lb' \ (L_Lb \ (X - mu_x)));
    Z_draw = Z_mu + L_sig * randn(draw_stream, nstar, 1);

    if k > burnin && all(isfinite(Z_draw))
        sum_mu = sum_mu + Z_mu;
        nsamp = nsamp + 1;
        draws(:, nsamp) = Z_draw;
    end
end

draws = draws(:, 1:max(nsamp, 1));
mu_hat = sum_mu / max(nsamp, 1);
if nsamp > 1
    var_pt = var(draws, 0, 2);
    ci = quantile(draws', [0.025, 0.975]);
    ci_lo = ci(1, :)';
    ci_hi = ci(2, :)';
else
    var_pt = max(diag(Lambda_sig), 0);
    ci_lo = mu_hat - 1.96 .* sqrt(max(var_pt, 1e-12));
    ci_hi = mu_hat + 1.96 .* sqrt(max(var_pt, 1e-12));
end
var_pt = max(var_pt, 1e-12);
end

function yt_s = CGP_BS_2D(hyp_sol, X, y, yt, dj)
[K_yy, Kd_yystar, Kdd_ystar, Kd_ystary] = covSEard_GP(hyp_sol.cov, y, yt, dj);

L_yy = jitterchol(K_yy);
X_mu = X - hyp_sol.mean;
alpha_mu = L_yy' \ (L_yy \ X_mu);

mu_Kdd = Kd_ystary * alpha_mu;
v_mu = L_yy \ Kd_yystar;
cov_Kdd = Kdd_ystar - v_mu' * v_mu;

nstar = size(yt, 1);
set_num = 0;
prob_y = normcdf(zeros(nstar - set_num, 1), mu_Kdd, diag(sqrt(cov_Kdd)));

th_hd = 1e-200;
yt_s = [];
yt_starg = yt;
min_dist_tol = 1e-3;

while max(prob_y) > th_hd
    set_num = set_num + 1;
    temp = find(prob_y == max(prob_y));
    lg = length(temp);

    if lg ~= 1
        a_mat = temp(1);
        temp_idx = 0;
        for i = 1:lg
            if temp(i) ~= (a_mat + i - 1)
                temp_idx = i - 1;
                break;
            end
        end
        if temp_idx ~= 0
            if mod(temp_idx, 2) == 0
                temp_va = yt(temp(temp_idx / 2), :);
            else
                temp_va = yt(temp((temp_idx + 1) / 2), :);
            end
        else
            if mod(lg, 2) == 0
                temp_va = yt(temp(lg / 2), :);
            else
                temp_va = yt(temp((lg + 1) / 2), :);
            end
        end
    else
        temp_va = yt(temp, :);
    end

    if ~isempty(yt_s)
        d2 = sum((yt_s - temp_va).^2, 2);
        if any(d2 < min_dist_tol^2)
            set_num = set_num - 1;
            keep_mask = true(size(yt, 1), 1);
            for rr = 1:size(yt, 1)
                if sum((yt(rr, :) - temp_va).^2) < min_dist_tol^2
                    keep_mask(rr) = false;
                end
            end
            yt = yt(keep_mask, :);
            mu_Kdd = mu_Kdd(keep_mask, :);
            cov_Kdd = cov_Kdd(keep_mask, keep_mask);
            prob_y = normcdf(zeros(size(mu_Kdd, 1), 1), mu_Kdd, diag(sqrt(cov_Kdd)));
            continue;
        end
    end

    yt_s = [yt_s; temp_va]; %#ok<AGROW>

    [K_yy, Kd_yyts, Kdd_yts, Kd_ytsy] = covSEard_GP(hyp_sol.cov, y, yt_s, dj);
    mu_Kddnew = Kd_ytsy * alpha_mu;
    v_munew = L_yy \ Kd_yyts;
    cov_Kddnew = Kdd_yts - v_munew' * v_munew;

    M = 501;
    Zd = zeros(set_num, M);

    for k = 2:M
        mu_S = zeros(set_num, 1);
        sigma_S = zeros(set_num, 1);

        for ii = 1:set_num
            if set_num ~= 1
                temp_s = cov_Kddnew(ii, :);
                temp_s(ii) = [];
                temp_S = cov_Kddnew;
                temp_S(ii, :) = [];
                temp_S(:, ii) = [];

                if ii > 1 && ii < set_num
                    temp_zs = [Zd(1:ii-1, k); Zd(ii+1:set_num, k-1)];
                elseif ii == 1
                    temp_zs = Zd(2:set_num, k-1);
                else
                    temp_zs = Zd(1:set_num-1, k);
                end

                mu_dSi = mu_Kddnew;
                mu_dSi(ii) = [];

                tempS_chol = jitterchol(temp_S);
                temp_alpha = tempS_chol' \ (tempS_chol \ (temp_zs - mu_dSi));
                mu_S(ii) = mu_Kddnew(ii) + temp_s * temp_alpha;

                tempS_v = tempS_chol \ (temp_s');
                sigma_S(ii) = sqrt(cov_Kddnew(ii, ii) - tempS_v' * tempS_v);
            else
                mu_S(ii) = mu_Kddnew;
                sigma_S(ii) = sqrt(cov_Kddnew);
            end

            temprand = normcdf(0, mu_S(ii), sigma_S(ii));
            u = temprand + (1 - temprand) * rand(1);
            Zd(ii, k) = norminv(u, mu_S(ii), sigma_S(ii));

            if Zd(ii, k) == Inf || Zd(ii, k) == -Inf
                Zd(ii, k) = 0;
            end
        end
    end

    if nstar - set_num > 0
        Zd_temp = mean(Zd(:, 51:M), 2);
        yt_sl = yt_starg(~ismember(yt_starg, yt_s, 'rows')', :);

        Kcov = [Kdd_yts, Kd_ytsy; Kd_yyts, K_yy];
        Kcov_chol = jitterchol(Kcov);
        Kmean = [Zd_temp; X - hyp_sol.mean];
        alpha_Kcov = Kcov_chol' \ (Kcov_chol \ Kmean);

        Kdd_ytslys = covSEard_GPD(hyp_sol.cov, yt_sl, yt_s, dj);
        Kdd_ysytsl = covSEard_GPD(hyp_sol.cov, yt_s, yt_sl, dj);
        [K_yy, Kd_yytsl, Kdd_ytsl, Kd_ytsly] = covSEard_GP(hyp_sol.cov, y, yt_sl, dj);

        temp_list = [Kdd_ytslys, Kd_ytsly];
        temp_up = [Kdd_ysytsl; Kd_yytsl];

        mu_Kl = temp_list * alpha_Kcov;
        v_Kl = Kcov_chol \ temp_up;
        cov_Kl = Kdd_ytsl - v_Kl' * v_Kl;
        cov_Kl = cov_Kl / (M - 50);

        prob_y = normcdf(zeros(nstar - set_num, 1), mu_Kl, diag(sqrt(cov_Kl)));
        yt = yt_sl;
    else
        yt_s = yt_starg;
        break;
    end
end
end
