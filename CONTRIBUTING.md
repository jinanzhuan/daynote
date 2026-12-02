# 提交规范

本项目使用 git 管理，**每次修改都必须有提交记录**。

## 提交时机

一个提交 = 一件完整的事。以下情况必须提交：

- 完成一个功能或修复一个 bug
- 修改后通过构建（`xcodebuild build`）
- 改动涉及 `project.yml`（新增/删除源文件或资源）时，**先 `xcodegen generate` 再提交**，确保 `project.pbxproj` 与配置一致
- 一次会话结束前，把有价值的改动落盘

**不要**把「改了一半编译不过」的状态提交到 master。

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

## 分支

- `master` 保持可构建、测试通过
- 较大改动建议开分支：`git checkout -b feat/xxx`，完成后再合回
- 当前基线打了 tag `v0.1.0-baseline`

## 不要提交的内容

已在 `.gitignore` 中排除：`DerivedData/`、`build/`、`xcuserdata/`、
`*.sqlite*`、`.DS_Store`、`.zcode/`（本地工具产物）。
