function [W, b] = elm_layer(seed, width)
%ELM_LAYER  Hidden layer of an ELM, rebuilt from its seed.
%   [W, b] = elm_layer(seed, width): input weights W (width x 100) in [-1, 1] and biases b (width x 1)
%   in [0, 1]. Deterministic 32-bit generator (Mulberry32): the same seed gives exactly the same layer
%   on any machine. Uniform draws u_1, u_2, ... : W = 2 u - 1 filled row by row, then b.
N = 101 * width;
a = mod(double(seed) + (1:N)' * 1831565813, 2^32);         % state: a <- a + 0x6D2B79F5 (mod 2^32)
t = mul32(bitxor(a, bitshift(a, -15)), bitor(a, 1));
t = bitxor(t, mod(t + mul32(bitxor(t, bitshift(t, -7)), bitor(t, 61)), 2^32));
u = bitxor(t, bitshift(t, -14)) / 2^32;
W = 2 * reshape(u(1:100*width), 100, width)' - 1;
b = u(100*width+1:end);
end

function r = mul32(x, y)
% Product of two 32-bit integers modulo 2^32, exact in double precision (split into 16-bit halves).
xl = mod(x, 65536); xh = floor(x / 65536);
r = mod(xl .* y + mod(xh .* y, 65536) * 65536, 2^32);
end
