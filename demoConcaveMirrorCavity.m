function demoConcaveMirrorCavity()
%DEMOCONCAVEMIRRORCAVITY Demonstrate direct Kirchhoff propagation in a concave cavity.
%
% References:
%   [1] A. G. Fox and T. Li, "Resonant Modes in a Maser Interferometer,"
%       Bell System Technical Journal 40(2), 453-488 (1961).
%       Local copy used: /Users/zhaoyuemeng/Desktop/科研文献/阿秒激光科学/fox1961.pdf
%   [2] Wikipedia, "Kirchhoff's diffraction formula",
%       https://en.wikipedia.org/wiki/Kirchhoff%27s_diffraction_formula
%   [3] Wikipedia, "Fresnel diffraction",
%       https://en.wikipedia.org/wiki/Fresnel_diffraction
%   [4] Wikipedia, "Optical cavity",
%       https://en.wikipedia.org/wiki/Optical_cavity
%   [5] Wikipedia, "Multipass spectroscopic absorption cell",
%       https://en.wikipedia.org/wiki/Multipass_spectroscopic_absorption_cell
%   [6] Wikipedia, "Gaussian beam",
%       https://en.wikipedia.org/wiki/Gaussian_beam
%       Used for w(z), R(z), z_R, and Gaussian phase curvature.
%   [7] Wikipedia, "Complex beam parameter",
%       https://en.wikipedia.org/wiki/Complex_beam_parameter
%       Used for q-parameter mode matching context.

clear;
clc;

cfg = struct();
cfg.lambda = 1030e-9;  % Wavelength in SI units.
cfg.mirrorRadiusOfCurvature = 1;  % Mirror radius R; focal length f = R/2.
cfg.mirrorSeparation = 0.94*2*cfg.mirrorRadiusOfCurvature;  % Near-concentric cavity: L < 4f = 2R from [4].
cfg.nPasses = 24;
cfg.saveEvery = 1;
cfg.gridSize = [96, 96];  % Increase to [128, 128] after setup is verified; direct Kirchhoff integration is O(N^4), and the kernel phase must be sampled finely enough.
cfg.windowSize = [8e-3, 8e-3];  % This finite computational window is not a physical mirror aperture; enlarge it to reduce numerical window loss.
cfg.pixelPitch = 5.2e-6;  % Camera pixel pitch for TIFF input; edit to your camera.
cfg.roiSize = cfg.windowSize;
cfg.mirrorApertureRadius = Inf;  % This is overwritten below when cfg.cavityModel = 'modeCleaning'.
cfg.cavityModel = 'modeCleaning';  % Options: 'modeCleaning' for scaled Fox-Li loss filtering, or 'idealCavity' for infinite mirrors and modal beating.
cfg.mirrorApertureScale = 1.8;  % modeCleaning aperture radius = this value * matched mirror-mode radius.
cfg.blockSize = 128;
cfg.normalizeEachPass = true;  % Fox-Li mode cleaning usually renormalizes after each lossy pass to compare field shapes.
cfg.inputTiffPath = '';  % Put a TIFF path here, or leave empty for synthetic input.
cfg.inputMode = 'crescent';  % Options: 'matchedGaussian', 'wideGaussian', 'lensMismatchGaussian', 'distortedGaussian', 'crescent', 'ring', 'doubleSpot', 'clipped', 'tiltedComa', or 'tiff'.
cfg.inputPhaseMode = 'matchedMirror';  % Options: 'matchedMirror', 'flat', or 'customCurvature'.
cfg.inputPhaseCurvature = cfg.mirrorRadiusOfCurvature;  % Used when cfg.inputPhaseMode = 'customCurvature'. Positive means pre-focused for exp(-jkR) propagation.
cfg.wideGaussianScale = 1.5;  % Used when inputMode = 'wideGaussian'; 1.25 means 25 percent larger than the matched cavity mode.
cfg.lensMismatchWaistScale = 1.40;  % Used when inputMode = 'lensMismatchGaussian'; >1 means the focused waist is larger than the cavity eigenmode waist.
cfg.lensMismatchWaistShift = 0.01;  % Used when inputMode = 'lensMismatchGaussian'; meters, positive means waist is farther from the input mirror than the cavity center.
cfg.shapeSizeScale = 1.0;  % Multiplies the matched mirror-mode radius so odd shapes stay comparable in size.
cfg.outputPrefix = 'concave_cavity_demo';

if strcmpi(cfg.inputMode, 'tiff') || ~isempty(cfg.inputTiffPath)
    [U0, x, y, inputMeta] = readTiffBeamField(cfg.inputTiffPath, cfg);
    [U0, inputMeta] = applyDemoInputPhase(U0, x, y, cfg, inputMeta);
elseif strcmpi(cfg.inputMode, 'matchedGaussian')
    [U0, x, y, inputMeta] = makeDemoMatchedGaussian(cfg);
elseif strcmpi(cfg.inputMode, 'lensMismatchGaussian')
    [U0, x, y, inputMeta] = makeDemoLensMismatchGaussian(cfg);
else
    [U0, x, y, inputMeta] = makeDemoShapedBeam(cfg);
end

[Uref, referenceMeta] = makeDemoMatchedGaussianOnGrid(cfg, x, y);
cfg.referenceField = Uref;
cfg.referenceName = 'matchedGaussian';
cfg = applyDemoCavityModel(cfg, referenceMeta);

fprintf('Concave mirror cavity direct Kirchhoff simulation\n');
fprintf('-------------------------------------------------\n');
fprintf('lambda                 = %.6g m\n', cfg.lambda);
fprintf('mirror R               = %.6g m\n', cfg.mirrorRadiusOfCurvature);
fprintf('mirror f = R/2         = %.6g m\n', cfg.mirrorRadiusOfCurvature/2);
fprintf('mirror separation L    = %.6g m\n', cfg.mirrorSeparation);
fprintf('4f                     = %.6g m\n', 2*cfg.mirrorRadiusOfCurvature);
fprintf('stability g^2          = %.6g\n', (1 - cfg.mirrorSeparation/cfg.mirrorRadiusOfCurvature)^2);
fprintf('cavity model           = %s\n', cfg.cavityModel);
fprintf('mirror aperture radius = %.6g m\n', cfg.mirrorApertureRadius);
fprintf('grid                   = %d x %d\n', numel(x), numel(y));
fprintf('input source           = %s\n\n', inputMeta.source);

result = simulateConcaveMirrorCavity(U0, x, y, cfg);
plotDemoCavityResults(result, cfg);

cfgToSave = rmfieldIfPresent(cfg, {'referenceField'});  % Avoid storing a large duplicate complex field in the config.
save([cfg.outputPrefix, '_result.mat'], 'result', 'cfgToSave', 'inputMeta', '-mat');
fprintf('Saved result MAT file to %s_result.mat\n', cfg.outputPrefix);
fprintf('Saved plots to %s_snapshots.png and %s_diagnostics.png\n', cfg.outputPrefix, cfg.outputPrefix);
end

function [U0, x, y, meta] = makeDemoMatchedGaussian(cfg)
[nx, ny] = parseDemoGridSize(cfg.gridSize);
x = linspace(-cfg.windowSize(1)/2, cfg.windowSize(1)/2, nx);
y = linspace(-cfg.windowSize(2)/2, cfg.windowSize(2)/2, ny);
[U0, meta] = makeDemoMatchedGaussianOnGrid(cfg, x, y);
end

function [U0, meta] = makeDemoMatchedGaussianOnGrid(cfg, x, y)
[X, Y] = meshgrid(x, y);
mode = symmetricCavityGaussianMode(cfg);
U0 = exp(-(X.^2 + Y.^2)/mode.wMirror^2);  % [6] Gaussian amplitude at mirror plane: U ~ exp(-r^2/w^2).
U0 = applyQuadraticPhase(U0, X, Y, cfg.lambda, mode.RMirror);  % [6,7] Matched wavefront curvature: exp(+jk r^2/(2R)) for this exp(-jkR) code convention.
U0 = U0 ./ sqrt(trapz(y, trapz(x, abs(U0).^2, 2)));
meta.source = 'matchedGaussian';
meta.waistRadius = mode.w0;
meta.mirrorBeamRadius = mode.wMirror;
meta.rayleighRange = mode.zR;
meta.phaseMode = 'matchedMirror';
meta.phaseCurvature = mode.RMirror;
end

function [U0, x, y, meta] = makeDemoLensMismatchGaussian(cfg)
[nx, ny] = parseDemoGridSize(cfg.gridSize);
x = linspace(-cfg.windowSize(1)/2, cfg.windowSize(1)/2, nx);
y = linspace(-cfg.windowSize(2)/2, cfg.windowSize(2)/2, ny);
[X, Y] = meshgrid(x, y);

mode = symmetricCavityGaussianMode(cfg);
waistRadius = cfg.lensMismatchWaistScale * mode.w0;
waistToMirrorDistance = mode.z + cfg.lensMismatchWaistShift;
if waistToMirrorDistance < 0
    error('demoConcaveMirrorCavity:InvalidLensMismatch', ...
        'cfg.lensMismatchWaistShift places the waist behind the input mirror.');
end

zR = pi*waistRadius^2/cfg.lambda;  % [6] Gaussian Rayleigh range: z_R = pi*w_0^2/lambda.
mirrorRadius = waistRadius*sqrt(1 + (waistToMirrorDistance/zR)^2);  % [6] Beam radius at mirror: w(z)=w_0*sqrt(1+(z/z_R)^2).
if waistToMirrorDistance == 0
    phaseCurvature = Inf;  % [6] At a waist, R(z)=infinity.
else
    phaseCurvature = waistToMirrorDistance*(1 + (zR/waistToMirrorDistance)^2);  % [6] Gaussian wavefront curvature: R(z)=z*(1+(z_R/z)^2).
end

U0 = exp(-(X.^2 + Y.^2)/mirrorRadius^2);  % [6] Gaussian amplitude after a mismatched lens/focus condition.
U0 = applyQuadraticPhase(U0, X, Y, cfg.lambda, phaseCurvature);  % [6,7] Lens-position mismatch changes the mirror-plane wavefront curvature.
U0 = U0 ./ sqrt(trapz(y, trapz(x, abs(U0).^2, 2)));

meta.source = 'lensMismatchGaussian';
meta.matchedWaistRadius = mode.w0;
meta.matchedMirrorRadius = mode.wMirror;
meta.matchedPhaseCurvature = mode.RMirror;
meta.waistRadius = waistRadius;
meta.waistScale = cfg.lensMismatchWaistScale;
meta.waistToMirrorDistance = waistToMirrorDistance;
meta.waistShiftFromCavityCenter = cfg.lensMismatchWaistShift;
meta.rayleighRange = zR;
meta.mirrorBeamRadius = mirrorRadius;
meta.phaseMode = 'qMismatchFromLensPosition';
meta.phaseCurvature = phaseCurvature;
end

function [U0, x, y, meta] = makeDemoShapedBeam(cfg)
[nx, ny] = parseDemoGridSize(cfg.gridSize);
x = linspace(-cfg.windowSize(1)/2, cfg.windowSize(1)/2, nx);
y = linspace(-cfg.windowSize(2)/2, cfg.windowSize(2)/2, ny);
[X, Y] = meshgrid(x, y);

mode = symmetricCavityGaussianMode(cfg);
w = mode.wMirror * cfg.shapeSizeScale;
inputMode = lower(strtrim(cfg.inputMode));
theta = 12*pi/180;
Xr = X*cos(theta) + Y*sin(theta);
Yr = -X*sin(theta) + Y*cos(theta);

switch inputMode
    case 'distortedgaussian'
        base = exp(-(Xr.^2/(1.05*w)^2 + Yr.^2/(0.82*w)^2));  % [6] Elliptical Gaussian with matched-scale radius.
        ripple = max(1 + 0.10*cos(2*pi*X/cfg.windowSize(1)) ...
            + 0.06*sin(4*pi*Y/cfg.windowSize(2)), 0);
        amplitude = base .* ripple;

    case 'widegaussian'
        wideRadius = cfg.wideGaussianScale * mode.wMirror;
        amplitude = exp(-(X.^2 + Y.^2)/wideRadius^2);  % [6] Gaussian amplitude with radius larger than the matched mirror-plane mode.

    case 'crescent'
        outer = exp(-(X.^2 + Y.^2)/w^2);
        inner = 0.92*exp(-((X - 0.42*w).^2 + (Y + 0.04*w).^2)/(0.72*w)^2);
        amplitude = max(outer - inner, 0);  % Crescent amplitude: subtract an offset Gaussian from a matched-size Gaussian envelope.

    case 'ring'
        r = sqrt(X.^2 + Y.^2);
        amplitude = exp(-((r - 0.62*w)/(0.23*w)).^2);  % Annular beam amplitude with outer diameter comparable to the matched mode.

    case 'doublespot'
        spotRadius = 0.55*w;
        separation = 0.72*w;
        amplitude = exp(-((X - separation/2).^2 + Y.^2)/spotRadius^2) ...
            + 0.82*exp(-((X + separation/2).^2 + (Y - 0.08*w).^2)/(0.92*spotRadius)^2);

    case 'clipped'
        base = exp(-(X.^2 + Y.^2)/w^2);
        knifeEdge = 0.5*(1 + tanh((X + 0.18*w)/(0.055*w)));
        notch = 1 - 0.55*exp(-((X - 0.38*w).^2 + (Y + 0.22*w).^2)/(0.22*w)^2);
        amplitude = base .* knifeEdge .* max(notch, 0);

    case 'tiltedcoma'
        base = exp(-(Xr.^2/(0.95*w)^2 + Yr.^2/(1.08*w)^2));
        lopsided = max(1 + 0.38*(X/w) - 0.18*(Y/w).^2, 0);
        amplitude = base .* lopsided;

    otherwise
        error('demoConcaveMirrorCavity:UnknownInputMode', ...
            'Unknown cfg.inputMode "%s".', cfg.inputMode);
end

U0 = amplitude;
[U0, meta] = applyDemoInputPhase(U0, x, y, cfg, struct());
U0 = U0 ./ sqrt(trapz(y, trapz(x, abs(U0).^2, 2)));

meta.source = cfg.inputMode;
meta.matchedModeWaistRadius = mode.w0;
meta.matchedModeMirrorRadius = mode.wMirror;
if strcmpi(cfg.inputMode, 'wideGaussian')
    meta.wideGaussianScale = cfg.wideGaussianScale;
    meta.wideGaussianMirrorRadius = cfg.wideGaussianScale * mode.wMirror;
end
meta.shapeSizeScale = cfg.shapeSizeScale;
end

function [U0, meta] = applyDemoInputPhase(U0, x, y, cfg, meta)
[X, Y] = meshgrid(x, y);
mode = symmetricCavityGaussianMode(cfg);
phaseMode = lower(strtrim(cfg.inputPhaseMode));

switch phaseMode
    case 'matchedmirror'
        phaseCurvature = mode.RMirror;  % [6,7] Best Gaussian mode matching at the mirror plane uses wavefront curvature equal to mirror curvature.
        U0 = applyQuadraticPhase(U0, X, Y, cfg.lambda, phaseCurvature);
    case 'customcurvature'
        phaseCurvature = cfg.inputPhaseCurvature;
        U0 = applyQuadraticPhase(U0, X, Y, cfg.lambda, phaseCurvature);
    case 'flat'
        phaseCurvature = Inf;
    otherwise
        error('demoConcaveMirrorCavity:UnknownPhaseMode', ...
            'Unknown cfg.inputPhaseMode "%s".', cfg.inputPhaseMode);
end

meta.phaseMode = cfg.inputPhaseMode;
meta.phaseCurvature = phaseCurvature;
meta.phaseNote = 'Positive curvature uses exp(+1i*k*r^2/(2R)) to match the exp(-1i*kR) propagation convention.';
end

function U = applyQuadraticPhase(U, X, Y, lambda, curvatureRadius)
if isfinite(curvatureRadius)
    k = 2*pi/lambda;  % [1,6] Propagation constant: k = 2*pi/lambda.
    U = U .* exp(1i*k*(X.^2 + Y.^2)/(2*curvatureRadius));  % [6,7] Gaussian wavefront curvature term, sign matched to exp(-jkR).
end
end

function mode = symmetricCavityGaussianMode(cfg)
R = cfg.mirrorRadiusOfCurvature;
L = cfg.mirrorSeparation;
z = L/2;
if R <= z
    error('demoConcaveMirrorCavity:InvalidSymmetricMode', ...
        'For a symmetric stable cavity, mirrorRadiusOfCurvature must be greater than L/2.');
end
zR = sqrt(z*(R - z));  % [6,7] From R(z)=z*(1+(z_R/z)^2), solved as z_R=sqrt(z*(R-z)).
w0 = sqrt(cfg.lambda*zR/pi);  % [6] Gaussian waist radius: w_0=sqrt(lambda*z_R/pi).
wMirror = w0*sqrt(1 + (z/zR)^2);  % [6] Beam radius at mirror: w(z)=w_0*sqrt(1+(z/z_R)^2).
mode.z = z;
mode.zR = zR;
mode.w0 = w0;
mode.wMirror = wMirror;
mode.RMirror = R;
end

function cfg = applyDemoCavityModel(cfg, referenceMeta)
model = lower(strtrim(cfg.cavityModel));
switch model
    case 'modecleaning'
        cfg.mirrorApertureRadius = cfg.mirrorApertureScale * referenceMeta.mirrorBeamRadius;  % [1] Fox-Li filtering comes from finite mirror/aperture diffraction loss.
        cfg.normalizeEachPass = true;
    case 'idealcavity'
        cfg.mirrorApertureRadius = Inf;  % Infinite lossless mirror: higher-order modes beat instead of being filtered out.
    otherwise
        error('demoConcaveMirrorCavity:UnknownCavityModel', ...
            'Unknown cfg.cavityModel "%s".', cfg.cavityModel);
end
end

function plotDemoCavityResults(result, cfg)
figureVisibility = 'on';
if exist('OCTAVE_VERSION', 'builtin')
    graphics_toolkit('gnuplot');
    setenv('GNUTERM', 'pngcairo');
    figureVisibility = 'off';
end

xMm = 1e3*result.x;
yMm = 1e3*result.y;
figure('Name', 'Concave mirror cavity snapshots', 'Visible', figureVisibility, ...
    'Position', [100, 100, 1100, 760]);
snapshotCount = size(result.intensitySnapshots, 3);
indices = 1:snapshotCount;
nCols = ceil(sqrt(numel(indices)));
nRows = ceil(numel(indices)/nCols);
for k = 1:numel(indices)
    idx = indices(k);
    subplot(nRows, nCols, k);
    imagesc(xMm, yMm, result.intensitySnapshots(:, :, idx));
    axis image;
    axis xy;
    colorbar;
    title(sprintf('pass %d', result.snapshotPasses(idx)));
    xlabel('x (mm)');
    ylabel('y (mm)');
end
print(gcf, [cfg.outputPrefix, '_snapshots.png'], '-dpng', '-r200');

passes = (0:numel(result.power)-1).';
figure('Name', 'Concave mirror cavity diagnostics', 'Visible', figureVisibility, ...
    'Position', [120, 120, 1100, 520]);
subplot(1, 2, 1);
plot(passes, result.power, 'k-o', 'LineWidth', 1.2, 'MarkerSize', 3);
grid on;
xlabel('Pass index');
ylabel('Power proxy integral |U|^2 dxdy');
title('Power evolution');

subplot(1, 2, 2);
plot(passes, 1e3*result.wx, 'b-o', 'LineWidth', 1.2, 'MarkerSize', 3);
hold on;
plot(passes, 1e3*result.wy, 'r-s', 'LineWidth', 1.2, 'MarkerSize', 3);
grid on;
xlabel('Pass index');
ylabel('Second-moment radius (mm)');
title('Beam radius evolution');
legend('w_x', 'w_y', 'Location', 'northeast');
print(gcf, [cfg.outputPrefix, '_diagnostics.png'], '-dpng', '-r200');

if isfield(result, 'modeOverlap') && ~isempty(result.modeOverlap)
    figure('Name', 'Concave mirror cavity mode cleaning', 'Visible', figureVisibility, ...
        'Position', [140, 140, 900, 420]);
    subplot(1, 2, 1);
    plot(passes, result.modeOverlap, 'm-o', 'LineWidth', 1.2, 'MarkerSize', 3);
    grid on;
    ylim([0, 1]);
    xlabel('Pass index');
    ylabel('|<U_{ref}|U>|^2');
    title('Matched-mode overlap');

    subplot(1, 2, 2);
    plot(passes, result.passTransmission, 'k-o', 'LineWidth', 1.2, 'MarkerSize', 3);
    grid on;
    xlabel('Pass index');
    ylabel('Power before renormalization');
    title('Per-pass retained power');
    print(gcf, [cfg.outputPrefix, '_modecleaning.png'], '-dpng', '-r200');
end
end

function [nx, ny] = parseDemoGridSize(gridSize)
if isscalar(gridSize)
    nx = gridSize;
    ny = gridSize;
else
    nx = gridSize(1);
    ny = gridSize(2);
end
end

function s = rmfieldIfPresent(s, fields)
for k = 1:numel(fields)
    if isfield(s, fields{k})
        s = rmfield(s, fields{k});
    end
end
end
