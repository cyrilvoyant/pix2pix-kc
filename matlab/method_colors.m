function c = method_colors(n)
%METHOD_COLORS  Fixed, colour-blind-friendly colours, one per method (same order everywhere):
%   persistence, BLEND-LS, ELM S1, ELM S2, ELM S3, CLIPER.
c = [0.145 0.490 0.878; 0.957 0.447 0.188; 0.000 0.722 0.580; ...
     0.949 0.651 0.000; 0.933 0.498 0.675; 0.416 0.298 0.886];
if nargin, c = c(1:n, :); end
end
