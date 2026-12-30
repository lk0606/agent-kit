# agent-kit

> Portable rules and skills for AI coding agents — one canonical source, installed into **CodeBuddy / Trae / Trae CN / Cursor / Codex / Qoder / Qoder CN** with a single script.

一套可复用的 AI 编码规则与技能合集：仓库内只维护一份源文件，由 `scripts/install.sh` 按不同工具的目录规范安装。

## 内容

### Rules

| 名称 | 说明 |
| --- | --- |
| `analysis-before-code` | 当用户说「先分析 / 先不改代码 / 给方案/结论先 / 先看我的答案」或处于需求探索、方案确认阶段时触发：先分析不写码、逐条回应、主动列风险/缺口/决策点并给推荐、结尾等确认再实现。 |

### Skills

> `skills/` 目前为空，按下方「新增技能」规范添加即可。

## 支持的工具

| 工具 | 项目规则 | 全局规则 | 项目技能 | 全局技能 |
| --- | --- | --- | --- | --- |
| CodeBuddy | `.codebuddy/rules/<name>/RULE.mdc` | 无文件入口 | `.codebuddy/skills/<name>/` | `~/.codebuddy/skills/<name>/` |
| Trae | `.trae/rules/<name>.md` | `~/.trae/user_rules/<name>.md` | `.trae/skills/<name>/` | `~/.trae/skills/<name>/` |
| Trae CN | `.trae/rules/<name>.md` | `~/.trae-cn/user_rules/<name>.md` | `.trae/skills/<name>/` | `~/.trae-cn/skills/<name>/` |
| Cursor | `.cursor/rules/<name>.mdc` | 无文件入口（设置内 User Rules） | `.cursor/skills/<name>/` | `~/.cursor/skills/<name>/` |
| Qoder | `.qoder/rules/<name>.md`（trigger 适配） | `~/.qoder/rules/<name>.md`（trigger 适配） | `.qoder/skills/<name>/` | `~/.qoder/skills/<name>/` |
| Qoder CN | `.qoder/rules/<name>.md`（trigger 适配） | `~/.qoder-cn/rules/<name>.md`（trigger 适配） | `.qoder/skills/<name>/` | `~/.qoder-cn/skills/<name>/` |
| Codex | `AGENTS.md` 托管块 | `~/.codex/AGENTS.md` 托管块 | `.agents/skills/<name>/` | `~/.agents/skills/<name>/` |

补充说明：

- **技能共享路径**：Trae / Trae CN / Cursor / Codex 都会读取 `.agents/skills/`（全局为 `~/.agents/skills/`），因此 `--tool all` 安装技能时只写 `.codebuddy/skills`、`.qoder/skills` 和 `.agents/skills`，不重复复制多份。
- **Qoder 规则 frontmatter 适配**：Qoder 用 `trigger`（`always_on` / `model_decision` / `glob` / `manual`）决定生效方式，且 `alwaysApply: false` 会被当成仅手动触发。安装脚本会为 Qoder / Qoder CN 生成适配后的规则文件：`alwaysApply: false` + `description` → `trigger: model_decision`；有 `globs` → `trigger: glob` + `glob`；`alwaysApply: true` → `trigger: always_on`。因此 Qoder 规则始终是**生成的副本**（`--link` 不适用），源文件 `RULE.mdc` 保持原样供其他工具使用。
- **Qoder / Qoder CN 路径**：两份文档的项目级目录同为 `.qoder/`（项目内共用）；全局目录分别是 `~/.qoder/` 和 `~/.qoder-cn/`。Qoder CN 的全局技能目录 `~/.qoder-cn/skills/` 暂无官方 IDE 文档直接列出，按 CLI 用户配置目录推得，真机使用前请确认。
- **Codex 规则**：Codex 不读取独立规则文件，规则会被注入 `AGENTS.md` 中带标记的托管块（`<!-- agent-kit:start <name> -->` / `<!-- agent-kit:end <name> -->`）。重复安装会原地更新块内容，卸载只删除对应块，不会改动 `AGENTS.md` 里的其他内容。
- **Cursor / CodeBuddy 全局规则**：没有文件入口，安装脚本遇到 `rules --scope global` 时会跳过并提示。

## 安装

```sh
# 列出仓库内全部规则 / 技能
./scripts/install.sh list

# 单个工具，安装到当前项目
./scripts/install.sh install --tool codebuddy --scope project

# 安装到本机全局
./scripts/install.sh install --tool trae-cn --scope global

# 一次安装全部支持的规则与技能到当前项目（技能走共享路径去重）
./scripts/install.sh install --tool all --scope project

# 只安装指定条目 / 指定类型
./scripts/install.sh install --tool cursor --scope project --only analysis-before-code
./scripts/install.sh install --tool codex --scope global --type skills
```

### 选项

| 选项 | 说明 |
| --- | --- |
| `--tool <tool>` | `codebuddy` / `trae` / `trae-cn` / `cursor` / `codex` / `qoder` / `qoder-cn` / `all` |
| `--scope <scope>` | `project`（相对 `--target-dir`，默认当前目录）或 `global`（`~`） |
| `--type <type>` | `rules` / `skills` / `all`（默认 `all`） |
| `--only <names>` | 逗号分隔的规则/技能名，只安装这些条目 |
| `--target-dir <dir>` | `--scope project` 时的项目根目录，默认为当前目录 |
| `--link` | 用软链代替复制（规则文件、技能目录），便于本地调试；Qoder 规则因需改写 frontmatter 始终写入副本，Codex 的 `AGENTS.md` 托管块始终为写入 |
| `--force` | 覆盖已存在的目标文件/目录（默认检测到同名会跳过并提示） |
| `--dry-run` | 只打印计划执行的动作，不写入任何文件 |

### 卸载

```sh
./scripts/install.sh uninstall --tool all --scope project
./scripts/install.sh uninstall --tool codex --scope global --only analysis-before-code
```

卸载会移除安装时复制/软链的文件与目录，以及 `AGENTS.md` 中对应的托管块。

## 仓库结构

```text
agent-kit/
├── README.md
├── LICENSE
├── .gitignore
├── rules/
│   └── <rule-name>/
│       └── RULE.mdc          # 唯一源：YAML frontmatter + 正文
├── skills/
│   └── <skill-name>/
│       ├── SKILL.md          # 唯一源：name + description + 正文
│       └── ...               # 该技能附属文件（references/、scripts/、glossary.tsv 等）
└── scripts/
    └── install.sh            # 多工具映射安装/卸载脚本
```

## 新增规则

1. 新建 `rules/<rule-name>/RULE.mdc`，名称使用小写 kebab-case。
2. frontmatter 至少包含 `description` 与 `alwaysApply`，可加 `globs`：

```md
---
description: 规则的适用场景、触发词与要求（写清楚触发条件）
alwaysApply: false
globs: "src/**/*.ts"   # 可选：指定文件生效
---

# 规则标题

规则正文（Markdown）。
```

3. 在 README 的 Rules 表格补一行说明。

## 新增技能

1. 新建 `skills/<skill-name>/SKILL.md`，名称使用小写 kebab-case，目录名与 `name` 字段一致。
2. 技能需要附属文件时直接放进该技能目录，用相对路径引用：

```text
skills/weekly-report/
├── SKILL.md
└── references/
    └── format.md
```

3. `SKILL.md` frontmatter：

```md
---
name: <skill-name>
description: 这个技能做什么、何时使用，写清中英文触发词
---

# 技能标题

正文（步骤、模板、示例等）。
```

4. 在 README 的 Skills 表格补一行说明。

## License

[MIT](./LICENSE)
