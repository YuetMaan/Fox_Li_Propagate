function result = simulateConcaveMirrorCavity(U0, x, y, cfg)
%SIMULATECONCAVEMIRRORCAVITY Fox-Li style concave-mirror cavity simulation.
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
%   result = SIMULATECONCAVEMIRRORCAVITY(U0, x, y, cfg) propagates an
%   on-axis field between two identical concave mirrors. One pass means one
%   mirror-to-mirror transit followed by reflection at the receiving mirror.

cfg = fillSimulationDefaults(cfg);
validateattributes(U0, {'numeric'}, {'2d'});
validateattributes(x, {'numeric'}, {'vector', 'real', 'finite'});
validateattributes(y, {'numeric'}, {'vector', 'real', 'finite'});
if size(U0, 2) ~= numel(x) || size(U0, 1) ~= numel(y)
    error('simulateConcaveMirrorCavity:GridSizeMismatch', ...
        'U0 must have size numel(y)-by-numel(x).');
end

R = cfg.mirrorRadiusOfCurvature;
L = cfg.mirrorSeparation;
g = 1 - L/R;  % [4] Two identical spherical mirrors: g1 = g2 = 1 - L/R.
if g^2 < 0 || g^2 > 1
    warning('simulateConcaveMirrorCavity:UnstableCavity', ...
        'The identical-mirror stability parameter g^2 = %.4g is outside [0, 1].', g^2);
end

nSnapshots = floor(cfg.nPasses/cfg.saveEvery) + 1 + double(mod(cfg.nPasses, cfg.saveEvery) ~= 0);
snapshots = zeros([size(U0), nSnapshots]);
fields = cell(1, nSnapshots);
snapshotPasses = zeros(1, nSnapshots);

power = zeros(cfg.nPasses + 1, 1);
wx = zeros(cfg.nPasses + 1, 1);
wy = zeros(cfg.nPasses + 1, 1);
centroidX = zeros(cfg.nPasses + 1, 1);
centroidY = zeros(cfg.nPasses + 1, 1);
peakIntensity = zeros(cfg.nPasses + 1, 1);
passTransmission = ones(cfg.nPasses + 1, 1);
modeOverlap = [];
if isfield(cfg, 'referenceField') && ~isempty(cfg.referenceField)
    if any(size(cfg.referenceField) ~= size(U0))
        error('simulateConcaveMirrorCavity:ReferenceSizeMismatch', ...
            'cfg.referenceField must have the same size as U0.');
    end
    referenceField = normalizeFieldPower(cfg.referenceField, x, y);
    modeOverlap = zeros(cfg.nPasses + 1, 1);
else
    referenceField = [];
end

U = U0;
diag = beamDiagnostics2D(U, x, y);
[power(1), wx(1), wy(1), centroidX(1), centroidY(1), peakIntensity(1)] = unpackDiag(diag);
if ~isempty(referenceField)
    modeOverlap(1) = normalizedOverlap(U, referenceField, x, y);  % [1] Mode content diagnostic: normalized power overlap with the reference eigenmode.
end
snapshots(:, :, 1) = normalizeIntensity(U);
fields{1} = U;
snapshotPasses(1) = 0;
snapshotIndex = 2;

propOpts.blockSize = cfg.blockSize;
for passIndex = 1:cfg.nPasses
    previousPower = trapz(y, trapz(x, abs(U).^2, 2));
    U = kirchhoffPropagate2D(U, x, y, L, cfg.lambda, propOpts);  % [1] Eq. (1): propagate one mirror-to-mirror transit by the Kirchhoff integral.
    U = applyConcaveMirror(U, x, y, cfg.lambda, R, cfg.mirrorApertureRadius);  % [4] Reflection by centered concave mirror, f = R/2.
    rawPower = trapz(y, trapz(x, abs(U).^2, 2));
    if previousPower > 0
        passTransmission(passIndex + 1) = rawPower/previousPower;  % [1] Fox-Li loss per pass from finite mirror/aperture truncation.
    else
        passTransmission(passIndex + 1) = NaN;
    end

    if cfg.normalizeEachPass
        if rawPower > 0
            U = U ./ sqrt(rawPower);
        end
    end

    diag = beamDiagnostics2D(U, x, y);
    [power(passIndex+1), wx(passIndex+1), wy(passIndex+1), ...
        centroidX(passIndex+1), centroidY(passIndex+1), peakIntensity(passIndex+1)] = unpackDiag(diag);
    if ~isempty(referenceField)
        modeOverlap(passIndex + 1) = normalizedOverlap(U, referenceField, x, y);  % [1] Increasing overlap indicates Fox-Li mode cleaning toward the reference mode.
    end

    if mod(passIndex, cfg.saveEvery) == 0
        snapshots(:, :, snapshotIndex) = normalizeIntensity(U);
        fields{snapshotIndex} = U;
        snapshotPasses(snapshotIndex) = passIndex;
        snapshotIndex = snapshotIndex + 1;
    end
end

if snapshotPasses(snapshotIndex-1) ~= cfg.nPasses
    snapshots(:, :, snapshotIndex) = normalizeIntensity(U);
    fields{snapshotIndex} = U;
    snapshotPasses(snapshotIndex) = cfg.nPasses;
end

result.fields = fields;
result.intensitySnapshots = snapshots;
result.snapshotPasses = snapshotPasses;
result.power = power;
result.wx = wx;
result.wy = wy;
result.centroidX = centroidX;
result.centroidY = centroidY;
result.peakIntensity = peakIntensity;
result.passTransmission = passTransmission;
result.modeOverlap = modeOverlap;
result.x = x;
result.y = y;
result.finalField = U;
result.params = rmfieldIfPresent(cfg, {'referenceField'});
result.params.stabilityG = g;
result.params.stabilityGProduct = g^2;
end

function cfg = fillSimulationDefaults(cfg)
requiredFields = {'lambda', 'mirrorRadiusOfCurvature', 'mirrorSeparation', 'nPasses'};
for k = 1:numel(requiredFields)
    if ~isfield(cfg, requiredFields{k}) || isempty(cfg.(requiredFields{k}))
        error('simulateConcaveMirrorCavity:MissingConfig', ...
            'cfg.%s is required.', requiredFields{k});
    end
end
validateattributes(cfg.lambda, {'numeric'}, {'scalar', 'real', 'finite', 'positive'});
validateattributes(cfg.mirrorRadiusOfCurvature, {'numeric'}, {'scalar', 'real', 'finite', 'positive'});
validateattributes(cfg.mirrorSeparation, {'numeric'}, {'scalar', 'real', 'finite', 'positive'});
validateattributes(cfg.nPasses, {'numeric'}, {'scalar', 'integer', '>=', 1});
if ~isfield(cfg, 'saveEvery') || isempty(cfg.saveEvery)
    cfg.saveEvery = 1;
end
if ~isfield(cfg, 'mirrorApertureRadius') || isempty(cfg.mirrorApertureRadius)
    cfg.mirrorApertureRadius = Inf;
end
if ~isfield(cfg, 'blockSize') || isempty(cfg.blockSize)
    cfg.blockSize = 128;
end
if ~isfield(cfg, 'normalizeEachPass') || isempty(cfg.normalizeEachPass)
    cfg.normalizeEachPass = false;
end
validateattributes(cfg.saveEvery, {'numeric'}, {'scalar', 'integer', '>=', 1});
validateattributes(cfg.blockSize, {'numeric'}, {'scalar', 'integer', '>=', 1});
end

function normalized = normalizeIntensity(U)
I = abs(U).^2;
maxI = max(I(:));
if maxI > 0
    normalized = I ./ maxI;
else
    normalized = I;
end
end

function [power, wx, wy, centroidX, centroidY, peakIntensity] = unpackDiag(diag)
power = diag.power;
wx = diag.wx;
wy = diag.wy;
centroidX = diag.centroidX;
centroidY = diag.centroidY;
peakIntensity = diag.peakIntensity;
end

function diag = beamDiagnostics2D(U, x, y)
I = abs(U).^2;  % [1,2] Scalar optical intensity proxy: I = |U|^2.
[X, Y] = meshgrid(x, y);
power = trapz(y, trapz(x, I, 2));  % [1] Total power proxy over a mirror plane: integral |U|^2 dS.

if power <= 0
    diag.power = power;
    diag.centroidX = NaN;
    diag.centroidY = NaN;
    diag.wx = NaN;
    diag.wy = NaN;
    diag.peakIntensity = 0;
    return;
end

centroidX = trapz(y, trapz(x, X.*I, 2))/power;  % Second-moment centroid: <x> = integral xI dS / integral I dS.
centroidY = trapz(y, trapz(x, Y.*I, 2))/power;  % Second-moment centroid: <y> = integral yI dS / integral I dS.
varX = trapz(y, trapz(x, (X-centroidX).^2.*I, 2))/power;  % Second central moment in x.
varY = trapz(y, trapz(x, (Y-centroidY).^2.*I, 2))/power;  % Second central moment in y.

diag.power = power;
diag.centroidX = centroidX;
diag.centroidY = centroidY;
diag.wx = 2*sqrt(max(varX, 0));  % Gaussian 1/e^2 radius from second moment: w = 2*sigma.
diag.wy = 2*sqrt(max(varY, 0));  % Gaussian 1/e^2 radius from second moment: w = 2*sigma.
diag.peakIntensity = max(I(:));
end

function U = normalizeFieldPower(U, x, y)
power = trapz(y, trapz(x, abs(U).^2, 2));
if power > 0
    U = U ./ sqrt(power);
end
end

function overlap = normalizedOverlap(U, referenceField, x, y)
uPower = trapz(y, trapz(x, abs(U).^2, 2));
refPower = trapz(y, trapz(x, abs(referenceField).^2, 2));
if uPower <= 0 || refPower <= 0
    overlap = NaN;
    return;
end
innerProduct = trapz(y, trapz(x, conj(referenceField).*U, 2));  % [1] Modal projection coefficient over the mirror plane.
overlap = abs(innerProduct)^2/(uPower*refPower);
overlap = min(max(real(overlap), 0), 1);
end

function s = rmfieldIfPresent(s, fields)
for k = 1:numel(fields)
    if isfield(s, fields{k})
        s = rmfield(s, fields{k});
    end
end
end
