function r = binornd(n, p, varargin)
%BINORND Minimal binomial random fallback for systems without Statistics Toolbox.
if nargin > 2
    sz = [varargin{:}];
else
    sz = size(p);
end

if isscalar(p)
    p = repmat(p, sz);
end
p = min(max(real(p), 0), 1);

if isscalar(n) && n == 1
    r = double(rand(size(p)) < p);
    return;
end

r = zeros(size(p));
for k = 1:numel(p)
    r(k) = sum(rand(n, 1) < p(k));
end
end
