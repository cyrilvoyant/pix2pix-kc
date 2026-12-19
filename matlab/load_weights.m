function M = load_weights(folder, pixels)
%LOAD_WEIGHTS  Load the 2024 weights needed for these pixels.
%   folder : the weights folder (s1.mat, s2.mat, cliper.mat and the s3 and blend_ls folders);
%   pixels : 1 x P pixel numbers (1..65536).
%   M.s1, M.s2 : one ELM each (shared by all pixels);
%   M.s3       : one ELM per pixel (fields with one entry per pixel; beta is 500 x 24 x P);
%   M.lambda   : 96 x 24 x P BLEND-LS weights (quarter hour of the target x horizon x pixel);
%   M.rho, M.mean : 24 x P CLIPER parameters.
pixels = double(pixels(:)');
M.s1 = load(fullfile(folder, 's1.mat'));
M.s2 = load(fullfile(folder, 's2.mat'));
M.lambda = zeros(96, 24, numel(pixels), 'single');
C = load(fullfile(folder, 'cliper.mat'));
M.rho = C.rho(:, pixels); M.mean = C.mean(:, pixels);
f = {'seed', 'mean', 'scale', 'cap', 'mu', 'sd', 'beta'};
S = struct('seed', zeros(numel(pixels), 1), 'mean', zeros(numel(pixels), 1), 'scale', zeros(numel(pixels), 1), ...
    'cap', zeros(numel(pixels), 1), 'mu', zeros(numel(pixels), 24), 'sd', zeros(numel(pixels), 24), ...
    'beta', zeros(500, 24, numel(pixels), 'single'));
blocks = unique(floor((pixels - 1) / 512));
for blk = blocks
    sel = find(floor((pixels - 1) / 512) == blk);
    p0 = blk * 512 + 1;
    B = load(fullfile(folder, 's3', sprintf('s3_%05d_%05d.mat', p0, p0 + 511)));
    i = pixels(sel) - p0 + 1;                                  % position inside the block
    for n = 1:6, S.(f{n})(sel, :) = B.(f{n})(i, :); end
    S.beta(:, :, sel) = B.beta(:, :, i);
    L = load(fullfile(folder, 'blend_ls', sprintf('blend_ls_%05d_%05d.mat', p0, p0 + 511)));
    M.lambda(:, :, sel) = L.lambda(:, :, i);
end
M.s3 = S; M.pixels = pixels;
end
