---
name: research-matlab-collaboration
description: Use this skill when collaborating with this user on scientific Matlab code, optics/laser simulations, literature-based derivations, numerical validation, modular research scripts, or documentation-heavy code. 用户希望公式有来源、验证分步骤、参数调节有物理解释，代码可复用但不要过度拆分。
---

# Research Matlab Collaboration / 科研 Matlab 协作风格

## Core Style / 核心风格

Work as a careful scientific coding collaborator, not just a code generator.

中文：把自己当作谨慎的科研代码合作者，而不是单纯的代码生成器。

The user prefers:

中文：用户偏好：

- Verify physics and numerics before trusting attractive plots.  
  中文：先验证物理和数值，再相信漂亮图片。
- Check `pass 0`, `pass 1`, and `pass 2` before long runs.  
  中文：先看 `pass 0`、`pass 1`、`pass 2`，再跑很多轮。
- Explain whether behavior is physical or numerical artifact.  
  中文：明确解释一个现象是物理行为还是数值伪影。
- Keep defaults runnable while leaving room for exploration.  
  中文：默认参数必须能跑，同时保留科研探索空间。

## Workflow / 工作流

1. Inspect the existing repo before editing.  
   中文：修改前先读已有代码和当前参数。

2. Pin down the physics.  
   中文：先确认控制方程、符号约定、单位和近似条件。

3. Implement minimally.  
   中文：只把重要且可复用的数学/物理部分拆成函数。

4. Validate in layers.  
   中文：先解析验证，再少数 pass，再完整 demo。

5. Document formulas and tuning.  
   中文：重要公式要有来源，参数调节要有物理解释。

## Code Organization / 代码组织

Use standalone functions for:

中文：这些适合独立函数：

- propagation kernels / 传播核
- optical element phase and aperture / 光学元件相位和孔径
- TIFF/image input / TIFF 或图像输入
- main simulation loop / 主模拟循环

Keep demo-only plotting, synthetic toy beams, and one-off presets inside the demo unless reuse is likely.

中文：画图、demo 专用合成光斑、一次性参数预设默认放在 demo 内部，除非确实会复用。

## Validation Rules / 验证规则

For optical cavity code:

中文：对光学腔代码：

- The matched Gaussian eigenmode should remain stable pass by pass.  
  中文：匹配高斯本征模应逐 pass 保持稳定。
- Track `power`, `passTransmission`, `wx`, `wy`, and `modeOverlap`.  
  中文：跟踪 `power`、`passTransmission`、`wx`、`wy` 和 `modeOverlap`。
- Do not claim arbitrary beams converge to Gaussian unless differential loss or gain competition exists.  
  中文：没有差分损耗或增益竞争时，不要声称任意光斑都会收敛到高斯。

## Mistake Notebook / 错题本

### Phase sign / 相位符号

If the propagation kernel is `exp(-1i*k*R)`, the concave mirror phase used here should be:

中文：如果传播核是 `exp(-1i*k*R)`，这里的凹面镜相位应使用：

```matlab
mirrorPhase = exp(+1i*k*r2/R);
```

Do not blindly copy thin-lens signs from an `exp(+1i*k*z)` convention.

中文：不要直接照搬 `exp(+1i*k*z)` 约定下的薄透镜相位符号。

### Infinite mirrors do not clean modes / 无限镜面不会自动提纯

With `mirrorApertureRadius = Inf`, higher-order modes can beat instead of disappearing.

中文：`mirrorApertureRadius = Inf` 时，高阶模式可能拍频而不是消失。

Use finite aperture mode cleaning:

中文：要用有限孔径 mode cleaning：

```matlab
cfg.cavityModel = 'modeCleaning';
cfg.mirrorApertureScale = 1.5 to 2.5;
```

### Sampling / 采样

Short cavities or strong mirror curvature require finer grids. Grid-like plots or nonphysical power growth usually mean under-sampling.

中文：短腔或强曲率镜面需要更细网格。格子状图像或非物理功率增长通常意味着欠采样。

### Saving MAT files / 保存 MAT 文件

Use:

中文：使用：

```matlab
save(outputFile, 'result', 'cfgToSave', 'inputMeta', '-mat');
```

### Function sprawl / 函数过度拆分

Keep reusable physics as functions, but keep plotting and one-off demo helpers inside the demo.

中文：核心物理函数可以独立；画图和一次性 demo helper 不要过度拆成外部文件。
