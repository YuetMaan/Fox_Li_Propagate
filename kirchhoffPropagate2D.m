function U2 = kirchhoffPropagate2D(U1, x, y, z, lambda, opts)
%KIRCHHOFFPROPAGATE2D Direct scalar Kirchhoff propagation on one grid.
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
%   U2 = KIRCHHOFFPROPAGATE2D(U1, x, y, z, lambda) evaluates the direct
%   scalar integral from source grid (x,y) to the same observation grid.
%   SI units are used. U1 must be size numel(y)-by-numel(x).

if nargin < 6
    opts = struct();
end
validateattributes(U1, {'numeric'}, {'2d'});
validateattributes(x, {'numeric'}, {'vector', 'real', 'finite'});
validateattributes(y, {'numeric'}, {'vector', 'real', 'finite'});
validateattributes(z, {'numeric'}, {'scalar', 'real', 'finite', 'positive'});
validateattributes(lambda, {'numeric'}, {'scalar', 'real', 'finite', 'positive'});
if size(U1, 2) ~= numel(x) || size(U1, 1) ~= numel(y)
    error('kirchhoffPropagate2D:GridSizeMismatch', ...
        'U1 must have size numel(y)-by-numel(x).');
end
if numel(x) < 2 || numel(y) < 2
    error('kirchhoffPropagate2D:GridTooSmall', 'x and y must each contain at least two points.');
end
if ~isfield(opts, 'blockSize') || isempty(opts.blockSize)
    opts.blockSize = 128;
end

dx = mean(diff(x));
dy = mean(diff(y));
if max(abs(diff(x) - dx)) > 1e-9*max(abs(dx), eps) || ...
        max(abs(diff(y) - dy)) > 1e-9*max(abs(dy), eps)
    error('kirchhoffPropagate2D:NonuniformGrid', 'Direct integration expects uniform x and y grids.');
end
areaElement = abs(dx*dy);  % [1] Eq. (1): dS becomes dx*dy on a Cartesian mirror plane.
k = 2*pi/lambda;  % [1,2] Propagation constant: k = 2*pi/lambda.
prefactor = 1i*k/(4*pi);  % [1] Eq. (1): scalar Kirchhoff prefactor jk/(4*pi).

[X1, Y1] = meshgrid(x, y);
xSource = X1(:).';
ySource = Y1(:).';
uSource = U1(:);

[X2, Y2] = meshgrid(x, y);
xObs = X2(:);
yObs = Y2(:);
uObs = zeros(numel(xObs), 1);

for firstIdx = 1:opts.blockSize:numel(xObs)
    lastIdx = min(firstIdx + opts.blockSize - 1, numel(xObs));
    xo = xObs(firstIdx:lastIdx);
    yo = yObs(firstIdx:lastIdx);

    dX = xo - xSource;
    dY = yo - ySource;
    R12 = sqrt(dX.^2 + dY.^2 + z^2);  % [1] Eq. (1): R is source-to-observation distance.
    cosTheta = z ./ R12;  % [1] Eq. (1): cos(theta) is the axial projection of R/R.
    kernel = exp(-1i*k*R12) ./ R12 .* (1 + cosTheta);  % [1] Eq. (1): exp(-jkR)/R*(1+cos(theta)).
    uObs(firstIdx:lastIdx) = prefactor .* (kernel * uSource) .* areaElement;  % [1] Eq. (1): surface integral approximated by a Riemann sum.
end

U2 = reshape(uObs, size(U1));
end
