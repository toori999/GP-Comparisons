function x = norminv(p, mu, sigma)
%NORMINV Minimal normal inverse-cdf fallback for systems without Statistics Toolbox.
    if nargin < 2 || isempty(mu)
        mu = 0;
    end
    if nargin < 3 || isempty(sigma)
        sigma = 1;
    end
    p = real(p);
    mu = real(mu);
    sigma = max(abs(sigma), realmin);
    p = min(max(p, realmin), 1 - eps);
    x = mu + sigma .* sqrt(2) .* erfinv(2 .* p - 1);
end
