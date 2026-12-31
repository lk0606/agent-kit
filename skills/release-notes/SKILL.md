---
name: release-notes
description: "Generate concise Chinese release notes from git tags. Extracts commits between two version tags, classifies them into 新功能/优化/修复, and outputs a compact Markdown source block that keeps its format when pasted into Feishu. Use when the user asks for 发版说明 / release notes / 版本说明 / 发版 / release summary, e.g. 'v1.16.0 发版说明'."
---

# 发版说明生成

根据两个 git 版本 tag 之间的提交记录，生成简短的中文发版说明，输出可直接粘贴到飞书且保留 Markdown 格式的源码。

## 步骤

1. 确定版本范围
   - 版本号 `X.Y.Z` 对应 tag `vX.Y.Z`。
   - 用 `git tag --sort=-version:refname` 找到当前 tag 及其上一个 tag，范围为 `<上一tag>..<当前tag>`。
   - 无 tag 时退回用分支名或与上一个 release 提交对比。

2. 提取提交

   ```bash
   git log <prev>..<cur> --no-merges --pretty=format:'%h|%an|%ad|%s' --date=short
   ```

3. 过滤
   - 排除 `chore`（release、record journal、archive task 等）、纯 `docs`、`test` 类提交。
   - `docs` 若涉及用户可见文案或埋点枚举，视情况保留到对应分类。

4. 分类与合并
   - `feat` → 新功能；`perf` / `refactor` / 布局样式优化 → 优化；`fix` → 修复。
   - 同一主题的多个提交合并为一条（如「订阅弹窗」多次样式修改合并成一条）。
   - 描述写成「用户能理解」的一句话，不要照抄隐晦的 commit message。必要时读 `git show <hash>` 的 diff 判断实际改动，例如「修复 Banner 禁用请求类型在生产环境判断问题」应写成「统一各环境禁用指定 Banner 类型」。

5. 确定产品名称：标题必须带产品名，取当前仓库对应的产品名（vidmor → Vidmor，velvra → Velvra）。
6. 按下方格式输出，要求简短、中文。

## 输出格式

```markdown
# {产品名} v{版本号} 发版说明
发布日期：{tag 提交日期 YYYY-MM-DD}
## 新功能
- ...
## 优化
- ...
## 修复
- ...
```

## 关键坑（必须遵守）

1. 用代码块包裹 md 源码输出，不要把 markdown 直接当消息正文发：IDE 会先渲染正文、吃掉 `#`、`**` 等符号，用户复制到的是纯文本，贴飞书后无法识别格式。最终 md 放进代码块，让用户复制代码块内文字（不含上下围栏本身）。
2. md 源码内不留空行：标题行之间、列表行之间都不要空行。飞书会把空行转成空段落，导致标题上下间隙过大；标题行与下一行紧贴也能正确识别。
3. 飞书粘贴规则：带 `# `、`- `、`**` 的 md 源码粘贴进飞书会自动转成标题/列表/加粗（飞书官方文档《在文档中使用 Markdown》确认）。飞书不支持 md 表格和 Mermaid。
4. 简短：同主题合并，不逐条堆 commit，不附解释性说明文字。
5. 语言：中文。
6. 缩进：一律不使用 Tab；如需二级要点，用 **2 个空格**缩进，禁止 Tab（复制到飞书会丢失层级或被识别成代码块）。
