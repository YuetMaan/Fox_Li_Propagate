# Fox_Li_Propogate

这是一个用于双凹面镜光学腔的 Fox-Li / Kirchhoff 直接传播 Matlab 工具包。代码用于模拟一个轴上传播的复振幅光场在两个相同 concave mirror 之间来回传播、反射、被有限孔径筛选的过程。

代码用 Matlab 编写，也用 GNU Octave 做过基本测试。

文件夹名按你的要求保留为：`Fox_Li_Propogate`。

## 文件说明

- `demoConcaveMirrorCavity.m`  
  主 demo，从这里开始改参数和运行。

- `simulateConcaveMirrorCavity.m`  
  主模拟循环。负责 mirror-to-mirror Fox-Li 迭代，记录每个 pass 的光斑、束宽、功率、每 pass 保留功率，以及与匹配高斯模式的 overlap。

- `kirchhoffPropagate2D.m`  
  直接标量 Kirchhoff 衍射积分。这是最核心的数值物理函数。

- `applyConcaveMirror.m`  
  施加居中凹面镜的二次相位，并可选施加圆形孔径。

- `readTiffBeamField.m`  
  读取 `.tiff` 相机强度图，做背景扣除、裁剪、重采样，并转成平相位复振幅场。

- `runConcaveCavityTests.m`  
  基本 smoke test 和验证测试。

- `Fox_Li_Propogate_Theory.tex`  
  偏论文风格的理论说明，包含代码涉及的数学和物理公式。

## 快速开始

在 Matlab 或 Octave 中：

```matlab
cd('/Users/zhaoyuemeng/Desktop/code/Matlab/Codex_Matlab/Fox_Li_Propogate')
demoConcaveMirrorCavity
```

运行测试：

```matlab
runConcaveCavityTests
```

demo 会生成：

- `concave_cavity_demo_result.mat`
- `concave_cavity_demo_snapshots.png`
- `concave_cavity_demo_diagnostics.png`
- `concave_cavity_demo_modecleaning.png`

## 主要参数

所有距离默认使用 SI 单位。

```matlab
cfg.lambda = 1030e-9;
cfg.mirrorRadiusOfCurvature = 1.0;
cfg.mirrorSeparation = 0.94*2*cfg.mirrorRadiusOfCurvature;
cfg.nPasses = 24;
cfg.saveEvery = 1;
cfg.gridSize = [96, 96];
cfg.windowSize = [8e-3, 8e-3];
```

对于两个相同凹面镜，稳定参数是：

```matlab
g = 1 - cfg.mirrorSeparation/cfg.mirrorRadiusOfCurvature;
```

对称腔稳定条件：

```matlab
0 <= g^2 <= 1
```

近似等价于：

```matlab
0 < cfg.mirrorSeparation < 2*cfg.mirrorRadiusOfCurvature
```

代码假设每次光斑都打在镜子中心，不模拟 Herriott cell 的离轴多点轨迹，也不模拟镜面上的 spot rotation。

## 腔模型

推荐使用：

```matlab
cfg.cavityModel = 'modeCleaning';
```

这是 Fox-Li mode cleaning 模式。它会把有限孔径设置为匹配高斯模式半径的倍数：

```matlab
cfg.mirrorApertureRadius = cfg.mirrorApertureScale * referenceMeta.mirrorBeamRadius;
```

调节参数：

```matlab
cfg.mirrorApertureScale = 1.8;
```

`mirrorApertureScale` 越小，孔径损耗越强，收敛越快，但可能过度裁掉基模。  
`mirrorApertureScale` 越大，腔越接近无损理想腔，高阶模式可能保留很久，出现模拍频。

也可以使用：

```matlab
cfg.cavityModel = 'idealCavity';
```

这是无限镜面模式。它适合看 modal beating，但不应该期待任意光斑自动提纯成高斯，因为没有差分孔径损耗。

## 输入光斑模式

设置：

```matlab
cfg.inputMode = 'matchedGaussian';
```

可选模式：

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

### 匹配高斯模式

```matlab
cfg.inputMode = 'matchedGaussian';
```

生成对称腔在镜面平面上的高斯本征模式。这是最好的 sanity check：如果代码和采样没问题，它应该在多个 pass 后基本保持不变。

### 宽一点的高斯

```matlab
cfg.inputMode = 'wideGaussian';
cfg.wideGaussianScale = 1.5;
```

这个模式只改变光斑尺寸，让初始高斯半径比本征模式大，但仍然使用匹配的镜面相位曲率。它用于单独测试 size mismatch。

### 透镜位置/聚焦条件 mismatch 的高斯

```matlab
cfg.inputMode = 'lensMismatchGaussian';
cfg.lensMismatchWaistScale = 1.40;
cfg.lensMismatchWaistShift = 0.01;
```

这个模式更接近真实实验里的 mode mismatch。代码会定义一个错配的 Gaussian waist：

- waist 尺寸：`cfg.lensMismatchWaistScale * eigenmodeWaist`
- waist 位置：相对 cavity center 偏移 `cfg.lensMismatchWaistShift`

然后用 Gaussian beam 公式计算镜面平面上的光斑半径和波前曲率。  
`cfg.lensMismatchWaistShift` 为正，表示 waist 离输入镜更远，也就是 focus 点往腔内另一侧偏。

### 奇怪形状光斑

示例：

```matlab
cfg.inputMode = 'crescent';
cfg.inputMode = 'ring';
cfg.inputMode = 'doubleSpot';
cfg.inputMode = 'clipped';
cfg.inputMode = 'tiltedComa';
```

这些是合成振幅形状，尺寸和匹配模式半径挂钩：

```matlab
cfg.shapeSizeScale = 1.0;
```

它们的相位由 `cfg.inputPhaseMode` 单独控制。

## 输入相位

对合成光斑：

```matlab
cfg.inputPhaseMode = 'matchedMirror';
```

可选：

```matlab
'matchedMirror'
'flat'
'customCurvature'
```

`matchedMirror` 使用与腔模式匹配的镜面平面波前曲率。对于预聚焦进入腔的 beam，这是通常最合理的第一选择。

`flat` 表示平相位。

`customCurvature` 使用：

```matlab
cfg.inputPhaseCurvature = cfg.mirrorRadiusOfCurvature;
```

本代码的 Kirchhoff 核是 `exp(-1i*k*R)`，所以正曲率相位写成：

```matlab
exp(+1i*k*r^2/(2*R_phase))
```

这一点和很多使用 `exp(+i*k*z)` 传播约定的薄透镜公式符号相反，调相位时要特别注意。

## TIFF 输入

使用：

```matlab
cfg.inputMode = 'tiff';
cfg.inputTiffPath = '/absolute/path/to/beam.tiff';
cfg.pixelPitch = 5.2e-6;
```

TIFF 被视为强度图。复振幅的幅度取：

```matlab
U = sqrt(I)
```

然后根据 `cfg.inputPhaseMode` 添加初始相位。

重要 TIFF 参数：

```matlab
cfg.pixelPitch
cfg.roiSize
cfg.gridSize
cfg.windowSize
```

如果图像有相机背景，`readTiffBeamField.m` 会扣除低百分位背景并裁掉负值。

## 数值调参

直接 Kirchhoff 积分很慢。如果网格是 `N x N`，一次传播大约按 `N^4` 增长。

推荐起步：

```matlab
cfg.gridSize = [64, 64];   % 快速测试
cfg.gridSize = [96, 96];   % 默认折中
cfg.gridSize = [128, 128]; % 更细，但更慢
```

用 `cfg.windowSize` 设置物理计算窗口：

```matlab
cfg.windowSize = [8e-3, 8e-3];
```

窗口应该比匹配模式光斑半径大几倍，让光斑被充分包含；但窗口也不能在固定网格下过大，否则二次相位会欠采样。

如果你减小 ROC 或 cavity 长度，需要重新检查：

- `cfg.windowSize`
- `cfg.gridSize`
- `cfg.mirrorApertureScale`
- `cfg.lensMismatchWaistShift`

短腔或强曲率镜面通常需要更细采样。

## 输出诊断

`result` 结构包含：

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

关键诊断：

- `result.modeOverlap`：当前场和匹配高斯参考模式的归一化重叠度。mode cleaning 生效时通常会上升。
- `result.passTransmission`：每个 pass 在归一化前保留下来的功率，用于观察孔径/窗口损耗。
- `result.wx`、`result.wy`：二阶矩定义的高斯等效半径。

## 如何理解 mode cleaning

如果：

```matlab
cfg.cavityModel = 'idealCavity';
```

任意形状光斑可能表现出周期演化，而不是收敛。这是正常的：没有差分损耗时，高阶模式不会被清掉，只是以不同 Gouy phase 拍频。

如果：

```matlab
cfg.cavityModel = 'modeCleaning';
```

有限孔径会让不同空间模式有不同损耗。最低损耗模式会在很多 pass 后留下来，这就是 Fox-Li mode cleaning 图像。

## 参考文献

1. A. G. Fox and T. Li, "Resonant Modes in a Maser Interferometer," Bell System Technical Journal 40(2), 453-488 (1961).
2. Kirchhoff diffraction formula.
3. Fresnel diffraction / near-field scalar propagation.
4. Stable two-mirror optical cavity and Gaussian resonator modes.
5. Gaussian beam and complex beam parameter formulas.
