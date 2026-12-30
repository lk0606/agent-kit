---
name: weekly-report
description: >-
  Generate a concise Chinese weekly work report from this week's git commits
  and Cursor agent chat transcripts. Use when the user asks for 周报, 本周工作汇总,
  本周完成, weekly report, or on Friday when they want a work summary.
---

# 周报生成

根据本周 **git 提交** + **Cursor 聊天记录**，输出简洁汇报周报。

## 步骤

1. 确定时间范围：默认「本周一 00:00 ~ 今天」；用户指定则用用户范围。
2. 拉提交：`git log --since=… --until=… --author=<当前 git user.name> --pretty=format:"%h|%ad|%s" --date=short`；可看 `--stat` 辅助归类。
3. 拉聊天：扫描 `agent-transcripts` 本周会话，提取各会话首条/关键用户诉求（`<user_query>`），与提交交叉核对，补提交里看不出的意图。
4. 按主题归类（埋点、稳定性、体验、业务功能、发版等），合并重复，去掉 merge/琐碎样式微调除非是独立事项。
5. **只输出周报正文**，不要长篇分析、风险清单、下周计划（除非用户要求）。

## 输出格式（必须遵守）

```markdown
# M.D-M.D
## 本周完成
1. 主题A
  - 要点1
  - 要点2
2. 主题B
  - 要点1
3. 发版: vX.Y.Z（如有）
```

### 格式细则

- **一级标题**：起止日期，格式为 `M.D-M.D`（月日用 `.` 分隔，月日均不补零），例如 `8.3-8.7`、`7.27-7.31`。
- **二级标题**：固定写 `本周完成`。
- 下面按内容分 **编号主题**（1. 2. 3. …），主题名短、偏业务/模块（如「埋点与用户识别」「二级页面价值页」「AI Tools 适配」）。
- 每个主题下用 `-` 列表写 1～若干条具体完成项；一条一事，可含关键技术名（用 `` `code` ``）。
- **二级列表缩进**：主题下的 `-` 要点统一用 **2 个空格**缩进，形成主题下的子列表；**禁止使用 Tab**（Tab 复制到飞书/Notion 会丢失层级或被识别成代码块）。
- **禁止空行**：md 源码内不留空行，`# 日期`、`## 本周完成`、各编号主题、`-` 要点逐行紧贴。飞书会把空行转成空段落，导致标题与列表间距过大。
- 控制体量：通常 **3～6 个主题**，全文可读、可直接粘贴飞书/Notion；不要按日罗列，不要表格。
- 语气：汇报用、客观完成态，不写过程吐槽。

## 示例口吻

```markdown
# 7.27-7.31
## 本周完成
1. 二级页面价值页
  - PC/移动端 Overview 接入；无历史展示价值页，有历史切 History
  - 补登录 CTA / 订阅弹窗埋点与示例视频
2. AI Tools 适配
  - PC Tab + 移动端布局；上传禁用生成、蒙层可重传
3. 埋点与支付
  - PostHog 与自研订阅埋点统一；PayPal 到账轮询
4. 发版: v1.5.6
```
