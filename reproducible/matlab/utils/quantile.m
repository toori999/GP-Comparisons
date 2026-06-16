function qx = quantile(x, p, dim)
%QUANTILE Minimal sample quantile fallback for systems without Statistics Toolbox.
if nargin < 3 || isempty(dim)
    dim = find(size(x) ~= 1, 1);
    if isempty(dim)
        dim = 1;
    end
end

p = p(:);
if dim ~= 1
    perm = 1:ndims(x);
    perm([1 dim]) = perm([dim 1]);
    x = permute(x, perm);
    qtmp = quantile(x, p, 1);
    qx = ipermute(qtmp, perm);
    return;
end

x = sort(x, 1);
n = size(x, 1);
rest = size(x);
rest = rest(2:end);
x = reshape(x, n, []);

pos = 1 + (n - 1) .* p;
lo = floor(pos);
hi = ceil(pos);
w = pos - lo;

qx = zeros(numel(p), size(x, 2));
for i = 1:numel(p)
    qx(i, :) = (1 - w(i)) .* x(lo(i), :) + w(i) .* x(hi(i), :);
end
qx = reshape(qx, [numel(p), rest]);
end
