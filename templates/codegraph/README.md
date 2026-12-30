# codegraph 用法规则模板

代码探索优先使用 codegraph MCP 的可选用法规则，**`install.sh` 不会自动安装**。

## 适用前提

- 项目已按 codegraph 上游说明安装并配置好 codegraph MCP，且对应工具能调用 `codegraph_*` 系列工具。
- 未配置该 MCP 的项目不要启用本规则，避免诱导模型调用不存在的工具。

## 启用方式（手动复制）

把同目录的 `RULE.mdc` 复制到所用工具的规则目录，按需改名/改后缀：

| 工具 | 目标路径 |
| --- | --- |
| CodeBuddy | `.codebuddy/rules/codegraph/RULE.mdc` |
| Trae / Trae CN | `.trae/rules/codegraph.md` |
| Cursor | `.cursor/rules/codegraph.mdc` |
| Codex | 把正文追加到项目根 `AGENTS.md`（去掉 YAML frontmatter） |
| Qoder / Qoder CN | `.qoder/rules/codegraph.md`，并把 frontmatter 的 `alwaysApply: false` 改为 `trigger: model_decision` |

> Qoder 使用 `trigger` 判断生效方式，原始 frontmatter 里的 `alwaysApply: false` 会被当成仅手动触发，因此需要改为 `trigger: model_decision` 才能由说明自动匹配。
