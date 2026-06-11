function Uout = applyConcaveMirror(Uin, x, y, lambda, radiusOfCurvature, apertureRadius)
%APPLYCONCAVEMIRROR Apply centered concave-mirror reflection phase.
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
%   Uout = APPLYCONCAVEMIRROR(Uin, x, y, lambda, R) applies the paraxial
%   reflection phase of a concave spherical mirror. The equivalent thin-lens
%   focal length is f = R/2. This code follows the Fox-Li exp(-j k R)
%   propagation convention; with the opposite exp(+j k z) convention, the
%   mirror phase sign is also opposite.

if nargin < 6 || isempty(apertureRadius)
    apertureRadius = Inf;
end
validateattributes(Uin, {'numeric'}, {'2d'});
validateattributes(x, {'numeric'}, {'vector', 'real', 'finite'});
validateattributes(y, {'numeric'}, {'vector', 'real', 'finite'});
validateattributes(lambda, {'numeric'}, {'scalar', 'real', 'finite', 'positive'});
validateattributes(radiusOfCurvature, {'numeric'}, {'scalar', 'real', 'finite', 'positive'});
validateattributes(apertureRadius, {'numeric'}, {'scalar', 'real', 'positive'});
if size(Uin, 2) ~= numel(x) || size(Uin, 1) ~= numel(y)
    error('applyConcaveMirror:GridSizeMismatch', ...
        'Uin must have size numel(y)-by-numel(x).');
end

k = 2*pi/lambda;  % [1,2] Propagation constant: k = 2*pi/lambda.
[X, Y] = meshgrid(x, y);
r2 = X.^2 + Y.^2;
mirrorPhase = exp(1i*k*r2/radiusOfCurvature);  % [1] Eq. (1) uses exp(-jkR); matching a concave mirror gives exp(+jk r^2/R), with f = R/2.
Uout = Uin .* mirrorPhase;

if isfinite(apertureRadius)
    aperture = double(r2 <= apertureRadius^2);  % [1] Fox-Li finite mirror/aperture support; Inf disables edge loss.
    Uout = Uout .* aperture;
end
end
