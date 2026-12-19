function c = method_colors(n)
%METHOD_COLORS  Fixed colours, one per method (same order everywhere):
%   persistence, BLEND-LS, CLIPER, ELM.
c = [0.60 0.60 0.60; 0.957 0.447 0.188; 0.145 0.490 0.878; 0.000 0.722 0.580];
if nargin, c = c(1:n, :); end
end
