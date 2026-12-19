function M = load_weights(folder, pixels)
%LOAD_WEIGHTS  Load the 2024 weights needed for these pixels.
%   folder : the weights folder (elm.mat, cliper.mat and the blend_ls folder);
%   pixels : 1 x P pixel numbers (1..65536).
%   M.elm         : the ELM, one model shared by all pixels (seed of the hidden layer, ridge weights);
%   M.lambda      : 96 x 24 x P BLEND-LS weights (quarter hour of the target x horizon x pixel);
%   M.rho, M.mean : 24 x P CLIPER parameters.
pixels = double(pixels(:)');
M.elm = load(fullfile(folder, 'elm.mat'));
C = load(fullfile(folder, 'cliper.mat'));
M.rho = C.rho(:, pixels); M.mean = C.mean(:, pixels);
M.lambda = zeros(96, 24, numel(pixels), 'single');
blocks = unique(floor((pixels - 1) / 512));
for blk = blocks
    sel = find(floor((pixels - 1) / 512) == blk);
    p0 = blk * 512 + 1;
    L = load(fullfile(folder, 'blend_ls', sprintf('blend_ls_%05d_%05d.mat', p0, p0 + 511)));
    M.lambda(:, :, sel) = L.lambda(:, :, pixels(sel) - p0 + 1);
end
M.pixels = pixels;
end
