# agent-kit

> Portable rules and skills for AI coding agents — one canonical source, installed into **CodeBuddy / Trae / Trae CN / Cursor / Codex / Qoder / Qoder CN** with a single script.

一套可复用的 AI 编码规则与技能合集：仓库内只维护一份源文件，由 `scripts/install.sh` 按不同工具的目录规范安装。

## 内容

### Rules

| 名称 | 说明 |
| --- | --- |
| `analysis-before-code` | 当用户说「先分析 / 先不改代码 / 给方案/结论先 / 先看我的答案」或处于需求探索、方案确认阶段时触发：先分析不写码、逐条回应、主动列风险/缺口/决策点并给推荐、结尾等确认再实现。 |
| `minimal-implementation-plan` | 定义「最小化实现方案」：拆成最小可连续推进的步骤，每步只解决一个可观察目标，写清改动范围、保留逻辑、人工验证入口与通过标准。 |
| `cleanup-temp-files` | 调试/验证收尾必须清理本次产生的临时文件（`.playwright-cli/`、截图、临时脚本等），并 `git status` 自检无 `??` 残留。 |
| `dev-server-process` | 本地服务进程管理：只允许 kill 本次启动并记录 PID 的进程，禁止按端口反查或按进程名全量杀。 |
| `eslint-change-scope` | ESLint 只修复本次改动引入的 error，不顺手清理历史遗留告警；新增代码优先补类型/写法而不是 `eslint-disable`。 |
| `git` | Git 提交信息规范（`type: message` 与 type 枚举）及禁止 AI/CodeBuddy 署名、禁止自动提交。 |
| `ts` | TypeScript 编码规范（接口优先、禁 `any`、命名、类型组织、错误处理），`globs: *.ts,*.tsx,*.d.ts`。 |
| `vue` | Vue 3 SFC / Composition API 开发规范：`<script setup>`、命名、Props、路由、Pinia、SCSS，`globs: **/*.vue`。 |
| `english-user-facing-copy` | 生产环境用户可见文案必须为英文且通过 i18n key 提供，禁止硬编码与中英混写。 |
| `disable-feature-entry` | 暂时关闭功能入口时禁止注释模板属性破坏语法，必须用布尔开关门控并跑 lint 校验。 |
| `figma-pixel-perfect` | Figma 逐像素还原规范：以 `get_design_context` 为唯一依据、禁止臆测补样式、使用原始 SVG 资产、交付前清除 `data-node-id` 等还原标注。 |
| `figma-context-budget` | Figma MCP 上下文预算硬禁令：每任务截图 ≤1 次、每 node 只拉一次并落盘记账、超阈值或跨形态拆分还原单元、DOM ±1px 断言验证。 |

### Skills

| 名称 | 说明 |
| --- | --- |
| `release-notes` | 根据两个 git 版本 tag 之间的提交生成简短中文发版说明（标题带产品名：新功能/优化/修复），输出可直接粘贴飞书的紧凑 Markdown 源码块。 |
| `weekly-report` | 根据本周 git 提交 + Cursor 聊天记录生成简洁中文周报（本周完成：编号主题 + 要点），输出可直接粘贴飞书/Notion 的紧凑 Markdown 源码块。 |
| `figma-lean-restore` | Figma 低 token 还原工作流：设计数据落盘 `design.md`、MCP 调用台账 `mcp-log.md`、拆分谓词与跨会话恢复、DOM 量化断言（配合 `figma-pixel-perfect` / `figma-context-budget` 规则使用）。 |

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
├── templates/                # 可选模板，install.sh 不扫描，手动复制使用
│   └── codegraph/            # codegraph MCP 用法规则模板
└── scripts/
    └── install.sh            # 多工具映射安装/卸载脚本
```

## 可选模板（templates/）

`templates/` 下的文件不会被 `scripts/install.sh` 扫描或安装，仅作为条件性规则/示例供手动挑选使用。

| 模板 | 说明 |
| --- | --- |
| `codegraph` | 代码探索优先使用 codegraph MCP 的用法规则（仅项目已配置该 MCP 时适用）；启用方式见 `templates/codegraph/README.md` |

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

## 相关开源项目（不随本仓库分发）

本仓库只收录自研且通用的规则与技能；以下开源/上游项目由各自上游维护，**不随本仓库分发，也不由 `install.sh` 安装**。这里直接给出仓库地址与常用安装命令，照做即可；更细的配置、平台差异与更新说明再看各自的官方文档。

### Trellis

- 地址：<https://github.com/mindfold-ai/Trellis>（AGPL-3.0）
- 文档：<https://docs.trytrellis.app/zh/quickstart>
- 用途：开箱即用的 AI 编码工程化框架（Spec、任务 PRD、工作区记忆、多 Agent 工作流），`trellis-*` 系列技能随它按项目生成。
- 前置要求：Node.js >= 18、Python >= 3.9、git。
- 安装（在目标项目根目录执行）：

```sh
npm install -g @mindfoldhq/trellis@latest
trellis init -u <your-name> --codebuddy --cursor --codex --qoder
```

  `--codebuddy` / `--cursor` / `--codex` / `--qoder` 等平台参数按实际使用的工具取舍，不传则默认只初始化 Claude Code。升级：`npm install -g @mindfoldhq/trellis@latest && trellis update`。

### pua

- 地址：<https://github.com/tanweai/pua>（MIT）
- 用途：开源「PUA 万能激励引擎」排障/激励技能——任务失败 2 次以上或反复卡壳时，用大厂 PUA 话术驱动 AI 穷尽方案、系统化排障。
- 安装（Vercel Skills CLI，自动检测并安装到已使用的 AI 工具；装完重启对应工具）：

```sh
npx skills add tanweai/pua --skill pua
```

  其他安装方式（Claude Code 插件、CodeBuddy marketplace、Cursor `.mdc` 规则、Codex `/skills` 手动安装等）见上游 README 的 Install 章节。

### codegraph

- 地址：<https://github.com/colbymchenry/codegraph>（MIT；npm 包 `@colbymchenry/codegraph`）
- 用途：本地优先的代码知识图谱 CLI + MCP Server，为 AI 代理提供 `codegraph_search` / `codegraph_context` / `codegraph_trace` / `codegraph_impact` / `codegraph_explore` 等工具，减少 grep/read 轮次。
- 安装与初始化：

```sh
# 1. 安装 CLI（macOS / Linux 一键脚本；已有 Node 时也可用 npm install -g @colbymchenry/codegraph）
curl -fsSL https://raw.githubusercontent.com/colbymchenry/codegraph/main/install.sh | sh

# 2. 自动检测已安装的 AI 工具并写入 MCP 配置（Cursor / Codex 等按提示选择）
codegraph install

# 3. 在项目根目录建索引
cd <your-project>
codegraph init -i
```

  配置后重启对应工具。配套的「代码探索优先使用 codegraph MCP」用法规则见 [`templates/codegraph/`](./templates/codegraph/)（可选模板，`install.sh` 不默认安装）。

## License

[MIT](./LICENSE)
