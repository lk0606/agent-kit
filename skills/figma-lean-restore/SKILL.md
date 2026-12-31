---
name: figma-lean-restore
description: Figma 设计还原的低消耗工作流。当用户要求实现/还原/修改 Figma 设计（任意规模：单组件、单页面、双端或更复杂）时加载，与 figma-design-to-code 配合使用，在保证逐像素还原质量的前提下最小化 token 消耗。涵盖设计数据落盘、MCP 调用台账、DOM 量化断言验证。
---

# Figma 低消耗还原工作流

## Context

- 本 skill 与 `figma-design-to-code` 并行加载；硬性预算禁令见配套 rule `figma-context-budget`（禁令优先于官方 skill 的截图与并行拉取条款）。
- 语义数据（`get_design_context` 返回的坐标/样式 codegen）是**唯一还原依据**；质量验证靠 **DOM 测量值断言**而非截图视觉对比（当前模型不支持图像输入，base64 截图是纯 token 浪费）。
- 本工作流适用于任意规模的 UI 还原，**无场景分支**：规模差异由拆分谓词与自然伸缩机制处理——单组件自然退化为单表记录与单次断言，跨形态任务自动触发拆分。
- 落盘文件是跨会话与压缩恢复的唯一缓存：`design.md`（测量记录）、`mcp-log.md`（调用台账）、`design-baseline.png`（可选人工终审基准）。

## Workflow

### 1. 拆分判定

按谓词决定是否拆为多个还原单元：**预计拉取设计 node > 3 个，或跨形态（desktop / H5 / 多状态）→ 必须拆分**（拆为多个任务或多个会话）。每个还原单元独立闭环：拉取 → 落盘 → 实现 → 断言。未触发谓词则单会话完成全部闭环。

### 2. 拉取与落盘（design.md）

对当前还原单元的 node 调用 `get_design_context`（**每 node 仅 1 次**），返回后**立即**将关键测量值摘录到任务目录的 `design.md`（如项目有任务目录约定则放该目录，如 `.trellis/tasks/<task>/design.md`；否则可用 `.agent-tasks/<task>/design.md`；无正式任务目录时放系统临时目录，交付前按清理规则处理）：

- 摘录内容：坐标 / 尺寸 / 颜色 / 字号 / 行高 / 间距 / 圆角 / 渐变 / 字体。
- 按数据**自然层级**组织（形态 > 区块 > 元素），最简情况退化为单表：

```markdown
## desktop > 头部区（node 7042:123756）

| 元素 | node | x | y | w | h | 样式 |
| --- | --- | --- | --- | --- | --- | --- |
| 标题 | 7042:123760 | 413 | 54 | 357 | 81 | 34px PoppinsSemiBold #1f1a33, ls -1.36px |
| CTA 按钮 | 7042:123790 | 418 | 397 | 348 | 46 | radius 10, gradient 90deg #294ce2→#c22ffe |
```

- 数据缺失或被截断时：先读 design.md 恢复 → `get_metadata`（轻量）定位后按需拉单个子节点 → 仍拿不到则咨询用户（禁止幻想，见 rule `figma-pixel-perfect`）。

### 3. 调用台账（mcp-log.md）

**每次** Figma MCP 调用（`get_design_context` / `get_screenshot` / `get_metadata`）后，立即在任务目录 `mcp-log.md` 追加一行：

```markdown
| 时间 | 工具 | node | 目的 |
| --- | --- | --- | --- |
| 11-10 14:32 | get_design_context | 7042:123756 | 桌面弹窗整体布局 |
```

台账是 benchmark 验收的调用计数依据；缺失记账视为违反流程。

### 4. 人工终审截图（可选，预算内）

仅当需要给用户留下视觉终审基准时：`get_screenshot` **每任务最多 1 次**（跨形态拆分后每单元会话各享 1 次预算），返回后立即落盘：

```bash
printf '%s' '<base64>' | base64 -d > <任务目录>/design-baseline.png
# 超长时分段：printf '%s' '<前段>' >> /tmp/b64.txt && ... && base64 -d /tmp/b64.txt > design-baseline.png
```

并补记台账。禁止对同一 node 或近似范围第二次调用。

### 5. 跨会话恢复

新会话（含上下文压缩后）**先读** `design.md`、`mcp-log.md` 与 `design-baseline.png`，禁止重新拉取已落盘的设计数据。已完成的还原单元直接进入断言或增量修改。

## Verification（DOM 量化断言——交付前必做）

实现完成后，用 agent-browser 在真实页面上执行断言，对比 design.md 记录值：

**通过标准**：坐标差 ≤ 1px（容器 border 1px 属系统性偏移，可注明白名单）；颜色/字号逐项相等。

**覆盖度**：当前还原单元内**全部关键元素**（标题/卡片/CTA/列表项等，数量随单元范围自然伸缩）。

**断言命令模板**（已实测：800×534 弹窗 11 元素全部 ±1px 的同款形态）：

```bash
agent-browser eval "(() => {
  const qq = (sel) => { const el = document.querySelector(sel); if (!el) return null;
    const r = el.getBoundingClientRect();
    const root = document.querySelector('<还原单元根容器选择器>').getBoundingClientRect();
    return [+(r.x - root.x).toFixed(1), +(r.y - root.y).toFixed(1), +r.width.toFixed(1), +r.height.toFixed(1)]; };
  return JSON.stringify({
    title: qq('<标题选择器>'),   // design.md: 413,54,357,81
    cta: qq('<CTA选择器>'),      // design.md: 418,397,348,46
    // ... 单元内全部关键元素
  });
})()" --session <命名会话>
```

输出逐元素对比表（元素 | 设计值 | 实测值 | 差值 | 通过），任何超差项修复后**重跑断言**——断言可回归，改样式后不需要任何视觉信息即可复验。样式值可用 `getComputedStyle(el).fontSize / color` 同法断言。

## 违反补救

发现重复调用 MCP 后：立即落盘本次数据并补台账 → 后续只用文件 → 交付时如实报告。
