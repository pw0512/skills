# 独立可用的 AI Agent 技能集

把 5 个自制的工程类 Skill 整合、优化为**跨 Agent、跨项目可独立使用**的技能库。每个技能只依赖自身目录内的文件，统一使用标准 Front-matter（`name` + `description`），不含平台锁定字段、内部工作流绑定或个人标识。

## 技能清单

| 技能 | 用途 | 何时触发 | 附带资源 |
|---|---|---|---|
| [`design-api`](skills/design-api/SKILL.md) | 跨语言 REST API 设计规范：URL、HTTP 语义、状态码、统一响应体、校验、分页、文件传输、幂等与安全 | 设计新接口、评审现有 API、制定接口规范 | 单文件 |
| [`design-code`](skills/design-code/SKILL.md) | 高质量工程编码规范：SOLID、分层职责、事务、异常、日志、异步、SQL 安全、性能与实战案例 | 编写、重构或评审业务代码 | 单文件 |
| [`docs-standard`](skills/docs-standard/SKILL.md) | 项目文档规范：目录骨架、模板、Front-matter、存量迁移与结案归档 | 初始化 `docs/`、新建/修改文档、检查结构、归档历史文档 | 骨架、模板、3 个 PowerShell 脚本、迁移参考 |
| [`java-quality`](skills/java-quality/SKILL.md) | 基于《Effective Java》等四本书的 Java/OOP 代码质量知识库：条款速查、设计模式选用、坏味道信号 | 编写/评审/重构 Java 或 OOP 代码，按最佳实践优化 | 6 个按需加载的维度参考 |
| [`niudao-backend`](skills/niudao-backend/SKILL.md) | 牛刀（JUSTEP）低代码平台 Java 后端硬约定与高频 API 速查 | 仅在牛刀/JUSTEP 项目写后端代码时 | 3 份专题指南 + 67 篇官方文档快照（已脱敏） |

> `niudao-backend` 是平台专属规范；通用 Java 项目请使用 `java-quality` + `design-code`，不要套用 `/main` 路径、`CommonResponse` 等平台约定。

## 安装

任选一种方式：

**1. 复制到某个 Agent 的技能目录**（各 Agent 自动扫描 `skills/<name>/SKILL.md`）

```bash
git clone <本仓库地址> my-skills
cp -r my-skills/skills/<name> <agent-skills-dir>/<name>
```

常见 `<agent-skills-dir>` 示例：Claude Code `~/.claude/skills`、CodeBuddy `~/.codebuddy/skills`、Qoder `~/.qoder/skills`、WorkBuddy `~/.workbuddy/skills`、Cursor `<project>/.cursor/skills`。也可以直接把整个 `skills/` 目录放到项目内作为项目级技能。

**2. 作为项目内的子模块或只读副本**

```bash
git submodule add <本仓库地址> skills
```

加载后，Agent 会依据 `description` 自动判断何时启用；也可以直接点名技能（如"用 design-api 评审这个接口"）。

## 仓库结构

```
.
├── README.md
└── skills/
    ├── design-api/SKILL.md
    ├── design-code/SKILL.md
    ├── docs-standard/
    │   ├── SKILL.md
    │   ├── MAINTAINER.md
    │   ├── assets/          # 骨架、模板、种子
    │   ├── references/      # 落地与迁移参考
    │   └── scripts/         # init-docs / scan-docs / add-frontmatter
    ├── java-quality/
    │   ├── SKILL.md
    │   └── references/
    └── niudao-backend/
        ├── SKILL.md
        └── references/      # 专题指南 + docs_raw/ 官方文档快照
```

## 维护约定

- **Front-matter**：只保留 `name` 与 `description`，`name` 与目录名一致；不引入宿主工具专属字段。
- **路径**：技能内所有引用使用相对路径；`docs-standard` 用 `<skill-root>` 指代技能根目录。
- **脚本编码**：`docs-standard/scripts/*.ps1` 含中文字面量，必须保存为 **UTF-8 with BOM**（Windows PowerShell 5.1 否则乱码；Linux/macOS 用 `pwsh`）。
- **快照脱敏**：`niudao-backend/references/docs_raw/` 中的 Cookie、Token、内网 IP 与内部域名已替换为 `<...>` 占位符；`_index.json` 的 `len` 字段与脱敏后正文长度保持一致。
- **审核**：新增或修改技能后，检查 Front-matter、相对链接、锚点、示例代码与敏感信息。
