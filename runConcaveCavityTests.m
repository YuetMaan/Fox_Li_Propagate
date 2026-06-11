function runConcaveCavityTests()
%RUNCONCAVECAVITYTESTS Smoke and validation tests for cavity propagation.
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

fprintf('Running concave cavity tests...\n');
testDirectPropagationSmoke();
testGaussianWidthAfterShortPropagation();
testCavitySmoke();
fprintf('All concave cavity tests passed.\n');
end

function testDirectPropagationSmoke()
cfg = basicCfg(24, 0);
[U0, x, y] = makeTestGaussian(cfg);
U1 = kirchhoffPropagate2D(U0, x, y, 0.02, cfg.lambda, struct('blockSize', 64));
assert(all(isfinite(real(U1(:)))) && all(isfinite(imag(U1(:)))), ...
    'Kirchhoff propagation produced non-finite values.');
diag = localBeamDiagnostics(U1, x, y);
assert(diag.power > 0, 'Propagated field power should be positive.');
end

function testGaussianWidthAfterShortPropagation()
lambda = 1030e-9;
cfg = basicCfg(48, 0);
cfg.lambda = lambda;
cfg.windowSize = [6e-3, 6e-3];
cfg.syntheticWaistX = 0.55e-3;
cfg.syntheticWaistY = 0.55e-3;
[U0, x, y] = makeTestGaussian(cfg);

z = 1.0;
U1 = kirchhoffPropagate2D(U0, x, y, z, lambda, struct('blockSize', 96));
diag0 = localBeamDiagnostics(U0, x, y);
diag1 = localBeamDiagnostics(U1, x, y);

zR = pi*diag0.wx^2/lambda;  % [3] Gaussian Rayleigh range from existing gaussianBeam.m convention: z_R = pi*w_0^2/lambda.
expectedW = diag0.wx*sqrt(1 + (z/zR)^2);  % [3] Gaussian radius propagation: w(z) = w_0*sqrt(1+(z/z_R)^2).
relativeError = abs(diag1.wx - expectedW)/expectedW;
assert(relativeError < 0.02, ...
    'Gaussian width validation failed: relative error %.3g is too large.', relativeError);
end

function testCavitySmoke()
cfg = basicCfg(24, 4);
[U0, x, y] = makeTestGaussian(cfg);
result = simulateConcaveMirrorCavity(U0, x, y, cfg);
assert(numel(result.power) == cfg.nPasses + 1, 'Power trace length mismatch.');
assert(all(isfinite(result.power)), 'Power trace contains non-finite values.');
assert(all(result.power > 0), 'Power trace should stay positive.');
assert(isfield(result.params, 'stabilityGProduct'), 'Missing stability diagnostic.');
end

function cfg = basicCfg(gridN, nPasses)
cfg = struct();
cfg.lambda = 1030e-9;
cfg.mirrorRadiusOfCurvature = 0.12;
cfg.mirrorSeparation = 0.20;
cfg.nPasses = max(nPasses, 1);
cfg.saveEvery = 1;
cfg.gridSize = [gridN, gridN];
cfg.windowSize = [3e-3, 3e-3];
cfg.pixelPitch = 5.2e-6;
cfg.mirrorApertureRadius = Inf;
cfg.blockSize = 64;
cfg.normalizeEachPass = false;
cfg.syntheticWaistX = 0.55e-3;
cfg.syntheticWaistY = 0.50e-3;
cfg.syntheticPhaseStrength = 0;
end

function [U0, x, y] = makeTestGaussian(cfg)
if isscalar(cfg.gridSize)
    nx = cfg.gridSize;
    ny = cfg.gridSize;
else
    nx = cfg.gridSize(1);
    ny = cfg.gridSize(2);
end
x = linspace(-cfg.windowSize(1)/2, cfg.windowSize(1)/2, nx);
y = linspace(-cfg.windowSize(2)/2, cfg.windowSize(2)/2, ny);
[X, Y] = meshgrid(x, y);
U0 = exp(-(X.^2/cfg.syntheticWaistX^2 + Y.^2/cfg.syntheticWaistY^2));  % [3] Gaussian amplitude convention: U ~ exp(-x^2/w_x^2-y^2/w_y^2).
U0 = U0 ./ sqrt(trapz(y, trapz(x, abs(U0).^2, 2)));
end

function diag = localBeamDiagnostics(U, x, y)
I = abs(U).^2;
[X, Y] = meshgrid(x, y);
power = trapz(y, trapz(x, I, 2));
centroidX = trapz(y, trapz(x, X.*I, 2))/power;
centroidY = trapz(y, trapz(x, Y.*I, 2))/power;
varX = trapz(y, trapz(x, (X-centroidX).^2.*I, 2))/power;
varY = trapz(y, trapz(x, (Y-centroidY).^2.*I, 2))/power;
diag.power = power;
diag.wx = 2*sqrt(max(varX, 0));
diag.wy = 2*sqrt(max(varY, 0));
end
