# 提交规范

本项目使用 git 管理，**每次修改都必须有提交记录**。日常开发在 `dev` 分支进行，
稳定后合并到 `main`（见文末「分支约定」）。

## 提交时机

一个提交 = 一件完整的事。以下情况必须提交：

- 完成一个功能或修复一个 bug
- 修改后通过构建（`xcodebuild build`）
- 改动涉及 `project.yml`（新增/删除源文件或资源）时，**先 `xcodegen generate` 再提交**，确保 `project.pbxproj` 与配置一致
- 一次会话结束前，把有价值的改动落盘

**不要**把「改了一半编译不过」的状态提交到 `dev` 或 `main`。

## 提交信息格式

```
<类型>: <一句话说明>

<可选正文：为什么改、改了什么、有副作用要说明>
```

### 类型

| 类型 | 用途 |
|---|---|
| `feat` | 新功能 |
| `fix` | 修 bug |
| `refactor` | 重构，不改变行为 |
| `style` | 只改格式/命名，无逻辑变化 |
| `perf` | 性能优化 |
| `test` | 测试相关 |
| `docs` | 文档、README |
| `chore` | 构建、配置、依赖、清理 |

### 示例

```
fix: 收起态气泡被窗口裁切

hoverSummary 之前用 overlay + 负 offset 画到窗口外，改为放进固定的
bubbleSlot 区域并底部对齐。窗口高度同步加 40pt 气泡区。
```

```
feat: 新增「自定义形象」支持 GIF 动画

素材放 ~/Library/Application Support/TodayNote/mascots/，
同名 JSON 可配置台词与缩放。
```

## 提交前检查清单

```bash
xcodegen generate                          # 若改过 project.yml
xcodebuild -project TodayNote.xcodeproj \
  -scheme TodayNote -destination 'platform=macOS' build
xcodebuild -project TodayNote.xcodeproj \
  -scheme TodayNote -destination 'platform=macOS' test
git add -A && git commit -m "..."
```

## 分支约定

本仓库采用 `main` + `dev` 双分支（远端 GitHub 仓库的默认分支为 `main`）：

| 分支 | 职责 |
|---|---|
| `main` | 稳定分支。始终保持**可构建、测试全绿**，只接受从 `dev` 合入的完整成果 |
| `dev` | 日常开发分支。所有新功能、修改、实验都在这里进行 |

### 日常工作流

```bash
git checkout dev          # 开工前确认在 dev
# … 改代码 …
xcodegen generate         # 若改过 project.yml
xcodebuild -project TodayNote.xcodeproj \
  -scheme TodayNote -destination 'platform=macOS' test
git add -A && git commit -m "feat: ..."
```

### 把成果合回 main

只在 `dev` 已经构建通过、测试全绿时做：

```bash
git checkout main
git merge --no-ff dev -m "merge: dev → main（<这次带上了什么>）"
git tag -a vX.Y.Z -m "<版本说明>"    # 视情况打 tag
git checkout dev                     # 回到开发分支继续
```

用 `--no-ff` 保留合并记录，方便日后回溯「哪一批改动进入了稳定分支」。

### 其他

- 单次实验性尝试可临时开 `feat/xxx` 分支，验证完即可删除
- `main` 上不直接提交功能代码；紧急修复也从 `dev` 走
- 当前基线打了 tag `v0.1.0-baseline`（main 与 dev 共同起点）

## 不要提交的内容

已在 `.gitignore` 中排除：`DerivedData/`、`build/`、`xcuserdata/`、
`*.sqlite*`、`.DS_Store`、`.zcode/`（本地工具产物）。
