# Fox_Li_Propogate

Direct Kirchhoff/Fox-Li propagation tools for an on-axis beam in a two-concave-mirror cavity.

中文：这是一个用于双凹面镜光学腔的 Fox-Li / Kirchhoff 直接传播 Matlab 工具包，用来模拟复振幅光场在两个相同凹面镜之间反复传播、反射和被有限孔径筛选的过程。

The code is written for Matlab and has also been tested with GNU Octave.

中文：代码用 Matlab 编写，也用 GNU Octave 做过基本测试。

## Files / 文件说明

- `demoConcaveMirrorCavity.m`  
  Main editable demo. Start here.  
  中文：主 demo，从这里开始改参数和运行。

- `simulateConcaveMirrorCavity.m`  
  Runs the mirror-to-mirror Fox-Li iteration and records snapshots, beam radii, power, pass transmission, and matched-mode overlap.  
  中文：主模拟循环，负责 mirror-to-mirror Fox-Li 迭代，并记录每个 pass 的光斑、束宽、功率、每 pass 保留功率，以及与匹配高斯模式的重叠度。

- `kirchhoffPropagate2D.m`  
  Direct scalar Kirchhoff diffraction integral. This is the core numerical physics function.  
  中文：直接标量 Kirchhoff 衍射积分，是最核心的数值物理函数。

- `applyConcaveMirror.m`  
  Applies centered concave-mirror phase and optional circular aperture.  
  中文：施加居中凹面镜的二次相位，并可选施加圆形孔径。

- `readTiffBeamField.m`  
  Reads a `.tiff` intensity image, subtracts background, crops/resamples it, and converts it to a complex field.  
  中文：读取 `.tiff` 相机强度图，做背景扣除、裁剪、重采样，并转换为复振幅场。

- `runConcaveCavityTests.m`  
  Basic smoke and validation tests.  
  中文：基本 smoke test 和验证测试。

- `Fox_Li_Propogate_Theory.tex`  
  Paper-style theory note containing the mathematics and physics used by the code.  
  中文：偏论文风格的理论说明，包含代码涉及的数学和物理公式。

- `GIT_WORKFLOW.md`  
  Beginner-friendly Git workflow guide for this project.  
  中文：面向新手的 Git 标准操作说明。

## Quick Start / 快速开始

In Matlab or Octave:

中文：在 Matlab 或 Octave 中运行：

```matlab
cd('/Users/zhaoyuemeng/Desktop/code/Matlab/Codex_Matlab/Fox_Li_Propogate')
demoConcaveMirrorCavity
```

Run tests:

中文：运行测试：

```matlab
runConcaveCavityTests
```

The demo writes:

中文：demo 会生成：

- `concave_cavity_demo_result.mat`
- `concave_cavity_demo_snapshots.png`
- `concave_cavity_demo_diagnostics.png`
- `concave_cavity_demo_modecleaning.png`

## Main Parameters / 主要参数

All distances are SI units.

中文：所有距离默认使用 SI 单位。

```matlab
cfg.lambda = 1030e-9;
cfg.mirrorRadiusOfCurvature = 1.0;
cfg.mirrorSeparation = 0.94*2*cfg.mirrorRadiusOfCurvature;
cfg.nPasses = 24;
cfg.saveEvery = 1;
cfg.gridSize = [96, 96];
cfg.windowSize = [8e-3, 8e-3];
```

For two identical concave mirrors:

中文：对于两个相同凹面镜：

```matlab
g = 1 - cfg.mirrorSeparation/cfg.mirrorRadiusOfCurvature;
```

The symmetric cavity is stable when:

中文：对称腔稳定条件为：

```matlab
0 <= g^2 <= 1
```

approximately:

中文：近似等价于：

```matlab
0 < cfg.mirrorSeparation < 2*cfg.mirrorRadiusOfCurvature
```

The code assumes every pass hits the mirror center. It does not simulate off-axis Herriott-cell spot patterns or spot rotation.

中文：代码假设每次光斑都打在镜子中心，不模拟 Herriott cell 的离轴多点轨迹，也不模拟镜面上的 spot rotation。

## Cavity Model / 腔模型

Recommended mode-cleaning setting:

中文：推荐的 mode cleaning 设置：

```matlab
cfg.cavityModel = 'modeCleaning';
cfg.mirrorApertureScale = 1.8;
```

In this mode, the finite aperture is set relative to the matched Gaussian mode:

中文：该模式下，有限孔径会按匹配高斯模式半径的倍数设置：

```matlab
cfg.mirrorApertureRadius = cfg.mirrorApertureScale * referenceMeta.mirrorBeamRadius;
```

Smaller `mirrorApertureScale` gives stronger aperture loss and faster convergence, but may over-truncate the fundamental mode. Larger values make the cavity closer to lossless and allow higher-order modal beating to persist longer.

中文：`mirrorApertureScale` 越小，孔径损耗越强、收敛越快，但可能过度裁掉基模；越大则腔越接近无损理想腔，高阶模式拍频会保留更久。

Ideal lossless-like setting:

中文：接近理想无损腔的设置：

```matlab
cfg.cavityModel = 'idealCavity';
```

This is useful for observing modal beating. Do not expect arbitrary beams to purify into a Gaussian without differential loss or gain competition.

中文：这个设置适合观察模拍频。没有差分损耗或增益竞争时，不应期待任意光斑自动提纯成高斯。

## Input Beam Modes / 输入光斑模式

Available modes:

中文：可选模式：

```matlab
'matchedGaussian'
'wideGaussian'
'lensMismatchGaussian'
'distortedGaussian'
'crescent'
'ring'
'doubleSpot'
'clipped'
'tiltedComa'
'tiff'
```

### Matched Gaussian / 匹配高斯

```matlab
cfg.inputMode = 'matchedGaussian';
```

Creates the symmetric-cavity Gaussian eigenmode at the mirror plane. This is the best sanity check because it should remain nearly unchanged pass by pass.

中文：生成对称腔在镜面平面上的高斯本征模式。这是最好的 sanity check，因为如果代码和采样正确，它应该在多个 pass 后基本保持不变。

### Wide Gaussian / 宽一点的高斯

```matlab
cfg.inputMode = 'wideGaussian';
cfg.wideGaussianScale = 1.5;
```

Changes only the beam radius while keeping the matched mirror-plane phase curvature. This isolates size mismatch.

中文：只改变光斑尺寸，让初始高斯半径比本征模式大，但仍使用匹配镜面相位曲率。它用于单独测试 size mismatch。

### Lens-Mismatch Gaussian / 透镜位置或聚焦条件 mismatch 的高斯

```matlab
cfg.inputMode = 'lensMismatchGaussian';
cfg.lensMismatchWaistScale = 1.40;
cfg.lensMismatchWaistShift = 0.01;
```

This is closer to real experimental mode mismatch caused by lens placement or focusing error. The code defines a mismatched Gaussian waist, then computes the mirror-plane beam radius and wavefront curvature from Gaussian-beam formulas.

中文：这个模式更接近真实实验里由透镜位置或聚焦条件导致的 mode mismatch。代码先定义一个错配的 Gaussian waist，再用 Gaussian beam 公式计算镜面平面上的光斑半径和波前曲率。

Parameters:

中文：参数含义：

- `cfg.lensMismatchWaistScale`: waist radius relative to the eigenmode waist.  
  中文：waist 半径相对于本征 waist 的比例。
- `cfg.lensMismatchWaistShift`: waist position shift from the cavity center, in meters. Positive means farther from the input mirror.  
  中文：waist 相对 cavity center 的位置偏移，单位 m。正数表示 waist 离输入镜更远。

### Odd Synthetic Beams / 奇怪形状合成光斑

Examples:

中文：示例：

```matlab
cfg.inputMode = 'crescent';
cfg.inputMode = 'ring';
cfg.inputMode = 'doubleSpot';
cfg.inputMode = 'clipped';
cfg.inputMode = 'tiltedComa';
```

These are synthetic amplitude shapes whose size is tied to the matched mirror-mode radius:

中文：这些是合成振幅形状，尺寸和匹配模式半径挂钩：

```matlab
cfg.shapeSizeScale = 1.0;
```

## Input Phase / 输入相位

For synthetic shaped beams:

中文：对合成光斑：

```matlab
cfg.inputPhaseMode = 'matchedMirror';
```

Options:

中文：可选：

```matlab
'matchedMirror'
'flat'
'customCurvature'
```

`matchedMirror` uses the cavity-matched mirror-plane wavefront curvature. This is usually the most physical first choice for a pre-focused input beam.

中文：`matchedMirror` 使用与腔模式匹配的镜面平面波前曲率。对于预聚焦进入腔的 beam，这通常是最合理的第一选择。

The code uses the Kirchhoff kernel `exp(-1i*k*R)`, so positive curvature is applied as:

中文：本代码的 Kirchhoff 核是 `exp(-1i*k*R)`，因此正曲率相位写成：

```matlab
exp(+1i*k*r^2/(2*R_phase))
```

This sign can be opposite to thin-lens formulas written under an `exp(+i*k*z)` convention.

中文：这一点可能和使用 `exp(+i*k*z)` 传播约定的薄透镜公式符号相反。

## TIFF Input / TIFF 输入

```matlab
cfg.inputMode = 'tiff';
cfg.inputTiffPath = '/absolute/path/to/beam.tiff';
cfg.pixelPitch = 5.2e-6;
```

The TIFF is treated as intensity only:

中文：TIFF 被视为强度图：

```matlab
U = sqrt(I)
```

Then the initial phase is added according to `cfg.inputPhaseMode`.

中文：然后根据 `cfg.inputPhaseMode` 添加初始相位。

Important TIFF parameters:

中文：重要 TIFF 参数：

```matlab
cfg.pixelPitch
cfg.roiSize
cfg.gridSize
cfg.windowSize
```

## Numerical Tuning / 数值调参

The direct Kirchhoff integral is expensive. For an `N x N` grid, one propagation pass scales roughly like `N^4`.

中文：直接 Kirchhoff 积分很慢。如果网格是 `N x N`，一次传播大约按 `N^4` 增长。

Suggested grid sizes:

中文：推荐起步：

```matlab
cfg.gridSize = [64, 64];   % quick tests / 快速测试
cfg.gridSize = [96, 96];   % default balance / 默认折中
cfg.gridSize = [128, 128]; % finer but slower / 更细但更慢
```

Set the physical computational window:

中文：设置物理计算窗口：

```matlab
cfg.windowSize = [8e-3, 8e-3];
```

The window should contain the beam comfortably, but should not be too large at fixed grid size, otherwise quadratic phases become under-sampled.

中文：窗口应能充分包含光斑，但在固定网格下不能过大，否则二次相位会欠采样。

After changing ROC or cavity length, re-check:

中文：如果改变 ROC 或 cavity 长度，要重新检查：

- `cfg.windowSize`
- `cfg.gridSize`
- `cfg.mirrorApertureScale`
- `cfg.lensMismatchWaistShift`

## Output Diagnostics / 输出诊断

The `result` structure contains:

中文：`result` 结构包含：

```matlab
result.fields
result.intensitySnapshots
result.snapshotPasses
result.power
result.passTransmission
result.modeOverlap
result.wx
result.wy
result.centroidX
result.centroidY
result.finalField
result.params
```

Key diagnostics:

中文：关键诊断：

- `result.modeOverlap`: normalized overlap with the matched Gaussian reference mode.  
  中文：当前场和匹配高斯参考模式的归一化重叠度。
- `result.passTransmission`: retained power before optional renormalization.  
  中文：每个 pass 在归一化前保留下来的功率。
- `result.wx`, `result.wy`: second-moment Gaussian-equivalent radii.  
  中文：二阶矩定义的高斯等效半径。

## Interpreting Mode Cleaning / 如何理解 mode cleaning

If `cfg.cavityModel = 'idealCavity'`, arbitrary beams may show periodic evolution rather than convergence. This is expected: without differential loss, higher-order modes beat rather than disappear.

中文：如果 `cfg.cavityModel = 'idealCavity'`，任意形状光斑可能表现出周期演化而不是收敛。这是正常的：没有差分损耗时，高阶模式不会被清掉，只会以不同 Gouy phase 拍频。

If `cfg.cavityModel = 'modeCleaning'`, the finite aperture introduces different losses for different spatial modes. The lowest-loss mode is selected after many passes.

中文：如果 `cfg.cavityModel = 'modeCleaning'`，有限孔径会让不同空间模式具有不同损耗。很多 pass 后最低损耗模式会被筛选出来。

## References / 参考文献

1. A. G. Fox and T. Li, "Resonant Modes in a Maser Interferometer," Bell System Technical Journal 40(2), 453-488 (1961).
2. Kirchhoff diffraction formula.
3. Fresnel diffraction / near-field scalar propagation.
4. Stable two-mirror optical cavity and Gaussian resonator modes.
5. Gaussian beam and complex beam parameter formulas.
