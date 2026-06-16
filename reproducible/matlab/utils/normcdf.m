function p = normcdf(x, mu, sigma)
%NORMCDF Minimal normal cdf fallback for systems without Statistics Toolbox.
    if nargin < 2 || isempty(mu)
        mu = 0;
    end
    if nargin < 3 || isempty(sigma)
        sigma = 1;
    end
    x = real(x);
    mu = real(mu);
    sigma = max(abs(sigma), realmin);
    z = (x - mu) ./ (sigma .* sqrt(2));
    p = 0.5 .* erfc(-z);
end
