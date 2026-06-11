function [U0, x, y, meta] = readTiffBeamField(tiffPath, cfg)
%READTIFFBEAMFIELD Read a TIFF intensity image as a flat-phase beam field.
%
% References:
%   [1] A. G. Fox and T. Li, "Resonant Modes in a Maser Interferometer,"
%       Bell System Technical Journal 40(2), 453-488 (1961).
%   [2] Wikipedia, "Kirchhoff's diffraction formula",
%       https://en.wikipedia.org/wiki/Kirchhoff%27s_diffraction_formula
%   [3] Wikipedia, "Fresnel diffraction",
%       https://en.wikipedia.org/wiki/Fresnel_diffraction
%   [4] Wikipedia, "Optical cavity",
%       https://en.wikipedia.org/wiki/Optical_cavity
%   [5] Wikipedia, "Multipass spectroscopic absorption cell",
%       https://en.wikipedia.org/wiki/Multipass_spectroscopic_absorption_cell
%
%   The TIFF is interpreted as intensity only, so the complex field is
%   U = sqrt(I) with flat phase.

if nargin < 2
    cfg = struct();
end
if ~(ischar(tiffPath) || isstring(tiffPath))
    error('readTiffBeamField:InvalidPath', 'tiffPath must be a character vector or string scalar.');
end
tiffPath = char(tiffPath);
if exist(tiffPath, 'file') ~= 2
    error('readTiffBeamField:MissingFile', 'Cannot find TIFF file: %s', tiffPath);
end

cfg = fillReadDefaults(cfg);

raw = imread(tiffPath);
raw = double(raw);
if ndims(raw) == 3
    raw = mean(raw, 3);
end

background = percentileValue(raw(:), cfg.backgroundPercentile);
intensity = raw - background;
intensity(intensity < 0) = 0;
if max(intensity(:)) <= 0
    error('readTiffBeamField:EmptyImage', 'Image has no positive signal after background subtraction.');
end

[rows, cols] = size(intensity);
[colCentroid, rowCentroid] = imageCentroid(intensity);

roiPixelsX = min(cols, max(8, round(cfg.roiSize(1)/cfg.pixelPitch)));
roiPixelsY = min(rows, max(8, round(cfg.roiSize(2)/cfg.pixelPitch)));
x1 = max(1, round(colCentroid - roiPixelsX/2));
y1 = max(1, round(rowCentroid - roiPixelsY/2));
x2 = min(cols, x1 + roiPixelsX - 1);
y2 = min(rows, y1 + roiPixelsY - 1);
x1 = max(1, x2 - roiPixelsX + 1);
y1 = max(1, y2 - roiPixelsY + 1);
roi = intensity(y1:y2, x1:x2);

[nx, ny] = parseGridSize(cfg.gridSize);
oldX = linspace(-cfg.pixelPitch*(size(roi, 2)-1)/2, cfg.pixelPitch*(size(roi, 2)-1)/2, size(roi, 2));
oldY = linspace(-cfg.pixelPitch*(size(roi, 1)-1)/2, cfg.pixelPitch*(size(roi, 1)-1)/2, size(roi, 1));
x = linspace(-cfg.windowSize(1)/2, cfg.windowSize(1)/2, nx);
y = linspace(-cfg.windowSize(2)/2, cfg.windowSize(2)/2, ny);
[oldXGrid, oldYGrid] = meshgrid(oldX, oldY);
[newXGrid, newYGrid] = meshgrid(x, y);
resampledIntensity = interp2(oldXGrid, oldYGrid, roi, newXGrid, newYGrid, 'linear', 0);
resampledIntensity(resampledIntensity < 0) = 0;

U0 = sqrt(resampledIntensity);  % [1,2] Field amplitude from measured intensity: I = |U|^2, flat initial phase.
power = trapz(y, trapz(x, abs(U0).^2, 2));
if power > 0
    U0 = U0 ./ sqrt(power);
end

meta.source = tiffPath;
meta.background = background;
meta.inputCentroidPixel = [colCentroid, rowCentroid];
meta.cropPixelBounds = [x1, x2, y1, y2];
meta.pixelPitch = cfg.pixelPitch;
meta.roiSize = cfg.roiSize;
end

function cfg = fillReadDefaults(cfg)
if ~isfield(cfg, 'gridSize') || isempty(cfg.gridSize)
    cfg.gridSize = [96, 96];
end
if ~isfield(cfg, 'windowSize') || isempty(cfg.windowSize)
    cfg.windowSize = [8e-3, 8e-3];
end
if isscalar(cfg.windowSize)
    cfg.windowSize = [cfg.windowSize, cfg.windowSize];
end
if ~isfield(cfg, 'pixelPitch') || isempty(cfg.pixelPitch)
    cfg.pixelPitch = 5.2e-6;
end
if ~isfield(cfg, 'roiSize') || isempty(cfg.roiSize)
    cfg.roiSize = cfg.windowSize;
end
if isscalar(cfg.roiSize)
    cfg.roiSize = [cfg.roiSize, cfg.roiSize];
end
if ~isfield(cfg, 'backgroundPercentile') || isempty(cfg.backgroundPercentile)
    cfg.backgroundPercentile = 5;
end
end

function [cx, cy] = imageCentroid(intensity)
[rows, cols] = size(intensity);
[X, Y] = meshgrid(1:cols, 1:rows);
total = sum(intensity(:));
cx = sum(X(:).*intensity(:))/total;
cy = sum(Y(:).*intensity(:))/total;
end

function value = percentileValue(values, percentile)
values = sort(values(:));
idx = 1 + (numel(values)-1)*percentile/100;
lo = floor(idx);
hi = ceil(idx);
if lo == hi
    value = values(lo);
else
    value = values(lo)*(hi - idx) + values(hi)*(idx - lo);
end
end

function [nx, ny] = parseGridSize(gridSize)
if isscalar(gridSize)
    nx = gridSize;
    ny = gridSize;
else
    nx = gridSize(1);
    ny = gridSize(2);
end
validateattributes(nx, {'numeric'}, {'scalar', 'integer', '>=', 8});
validateattributes(ny, {'numeric'}, {'scalar', 'integer', '>=', 8});
end
