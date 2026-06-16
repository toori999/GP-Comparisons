function L = jitterchol(A, jitter, doSym)
%JITTERCHOL Cholesky factorization with escalating diagonal jitter.
if nargin < 2 || isempty(jitter), jitter = 1e-8; end
if nargin < 3, doSym = false; end

A = double(A);
if doSym
    A = (A + A') * 0.5;
end

[L, p] = chol(A, 'lower');
if p == 0
    return;
end

Asym = (A + A') * 0.5;
n = size(Asym, 1);
scale = max(1, norm(Asym, 'fro') / max(1, n));
jitter = max(jitter, eps(scale) * scale);

for k = 0:10
    shift = jitter * 10^k;
    [L, p] = chol(Asym + shift * eye(n), 'lower');
    if p == 0
        return;
    end
end

mineig = min(real(eig(Asym)));
shift = max(jitter, -mineig + jitter * scale);
[L, p] = chol(Asym + shift * eye(n), 'lower');
if p ~= 0
    error('jitterchol: SPD failure after adaptive jitter; min eigenvalue = %.3e', mineig);
end
end
