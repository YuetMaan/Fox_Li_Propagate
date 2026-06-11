# Git Workflow for This Project / 本项目 Git 操作手册

This guide is for daily updates to the `Fox_Li_Propogate` repository.

中文：这份手册用于你日常更新 `Fox_Li_Propogate` 仓库。

## Big Picture / 大图景

Git has two important places:

中文：Git 里有两个重要位置：

- Local repository: the version history on your computer.  
  中文：本地仓库，也就是你电脑里的版本历史。
- Remote repository: the GitHub copy.  
  中文：远端仓库，也就是 GitHub 上的备份。

The usual flow is:

中文：常规流程是：

```bash
edit files
git status
git diff
git add ...
git commit -m "message"
git push
```

中文理解：先改文件，然后检查改了什么，再选择要提交的文件，保存一个版本，最后上传到 GitHub。

## Step 0: Go to the Repository / 进入仓库

```bash
cd /Users/zhaoyuemeng/Desktop/code/Matlab/Codex_Matlab/Fox_Li_Propogate
```

Meaning:

中文：意义：

- All Git commands should be run inside the repository folder.
- Git only tracks files in this folder unless configured otherwise.

中文：所有 Git 命令都应该在这个仓库文件夹里运行。Git 只管理这个文件夹里的文件。

## Step 1: Check Status / 查看状态

```bash
git status
```

Short version:

中文：简短版本：

```bash
git status --short
```

Meaning:

中文：意义：

- Shows which files were modified.
- Shows which files are new and untracked.
- Shows which files are staged for commit.

中文：它告诉你哪些文件改了、哪些文件是新文件、哪些文件已经放进准备提交区。

Common symbols:

中文：常见符号：

```text
 M README.md      modified but not staged
M  README.md      staged
?? new_file.md    new untracked file
```

## Step 2: Inspect Changes / 查看具体改动

```bash
git diff
```

Meaning:

中文：意义：

- Shows line-by-line changes before staging.
- Use this before `git add` to avoid committing accidental edits.

中文：逐行显示这次到底改了什么。建议在 `git add` 前看一眼，避免把误改内容提交。

After staging, use:

中文：如果已经 `git add`，想看准备提交的内容：

```bash
git diff --staged
```

## Step 3: Stage Files / 加入准备提交区

Add all changes:

中文：加入所有改动：

```bash
git add .
```

Add one file:

中文：只加入某一个文件：

```bash
git add README.md
```

Meaning:

中文：意义：

- `git add` does not create a version yet.
- It only says: "I want these changes included in the next commit."

中文：`git add` 还没有真正保存版本，只是把改动放进“下一次 commit 的购物车”。

## Step 4: Commit / 保存一个本地版本

```bash
git commit -m "Update bilingual documentation"
```

Meaning:

中文：意义：

- Creates a snapshot in your local Git history.
- The message should explain what changed.

中文：`commit` 会在本地 Git 历史里保存一个版本快照。`-m` 后面的文字应说明这次改了什么。

Good commit messages:

中文：好的 commit message：

```bash
git commit -m "Fix mirror phase sign"
git commit -m "Add lens mismatch Gaussian input mode"
git commit -m "Update README with Git workflow"
```

Avoid vague messages:

中文：避免太含糊：

```bash
git commit -m "update"
git commit -m "changes"
```

## Step 5: Push to GitHub / 上传到 GitHub

```bash
git push
```

Meaning:

中文：意义：

- Uploads your local commits to GitHub.
- If you commit but do not push, GitHub will not show the update.

中文：`push` 会把本地 commit 上传到 GitHub。如果只 commit 不 push，GitHub 网页上看不到这次更新。

## Recommended Daily Routine / 推荐日常流程

```bash
cd /Users/zhaoyuemeng/Desktop/code/Matlab/Codex_Matlab/Fox_Li_Propogate

git status
git diff

git add .
git diff --staged

git commit -m "Describe the change"
git push
```

中文：推荐每次改完代码都这样走一遍：先看状态，再看具体改动，然后 add，再检查 staged 内容，然后 commit，最后 push。

## Before Committing Scientific Code / 提交科研代码前

Run at least:

中文：至少运行：

```matlab
runConcaveCavityTests
```

If you changed the demo physics, also run:

中文：如果改了 demo 物理逻辑，也运行：

```matlab
demoConcaveMirrorCavity
```

Check:

中文：检查：

- Does the matched Gaussian mode remain stable?
- Does `result.modeOverlap` behave as expected?
- Does `result.passTransmission` look physical?
- Are generated `.mat` and `.png` files ignored by Git?

中文：

- 匹配高斯模式是否稳定？
- `result.modeOverlap` 是否符合预期？
- `result.passTransmission` 是否物理？
- 生成的 `.mat` 和 `.png` 是否已经被 Git 忽略？

## Useful Commands / 常用命令

Show history:

中文：查看历史：

```bash
git log --oneline
```

Show remote:

中文：查看远端仓库：

```bash
git remote -v
```

Show current branch:

中文：查看当前分支：

```bash
git branch --show-current
```

Undo unstaged changes in one file:

中文：撤销某个文件尚未 add 的修改：

```bash
git restore README.md
```

Unstage a file after `git add`:

中文：已经 `git add` 后，把某个文件从准备提交区拿出来：

```bash
git restore --staged README.md
```

## A Mental Model / 一个直观理解

Think of Git as a research notebook for code:

中文：可以把 Git 当成代码版科研记录本：

- `git status`: what is currently different?  
  中文：现在有什么不一样？
- `git diff`: what exactly changed?  
  中文：具体哪几行变了？
- `git add`: put selected changes into the next record.  
  中文：把选中的改动放进下一条记录。
- `git commit`: write one formal record in the local notebook.  
  中文：在本地记录本里正式记一笔。
- `git push`: copy the notebook update to GitHub.  
  中文：把这条记录同步到 GitHub。
