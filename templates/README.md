# templates

本目录存放**可选模板**，不会被 `scripts/install.sh` 扫描或安装，仅作为示例 / 条件性规则供手动挑选使用。

- 通用且无条件生效的规则放 `rules/`，通用技能放 `skills/`。
- 仅在特定前提（如已配置某 MCP、特定项目架构）下才适用的规则放 `templates/<name>/`，由使用者按需复制并改写。

当前模板：

| 模板 | 说明 |
| --- | --- |
| `codegraph/` | 代码探索优先使用 codegraph MCP 的用法规则（需项目已配置 codegraph MCP） |
