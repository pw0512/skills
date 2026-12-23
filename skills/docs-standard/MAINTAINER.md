# 维护者手册（docs-standard）

> 面向**规范维护人**，不随骨架分发到项目。
> 项目侧只落地 `assets/skeleton/**` 与由种子生成的 `docs/README.md`；本文件、`references/`、`scripts/` 与 `assets/seeds/` 属于技能包自身，用于安装、维护与迁移。
> **`<skill-root>` = 技能包根目录，即 `SKILL.md` 所在目录**（等同于骨架规范中所称的「技能包」）。

---

## 一、包结构

```
docs-standard/
├── SKILL.md                       # AI 入口：工作流路由 + 操作约束
├── MAINTAINER.md                  # 本文件：安装与分发、发布约定（不随骨架分发）
├── references/                    # 按需查阅的参考资料（不随骨架分发）
│   └── 落地与迁移参考.md            # 落地路线、反例清单、迁移映射表
├── assets/skeleton/               # 骨架原文，逐字节复制到项目，不改写
│   └── docs/
│       ├── 00-meta/               # 规范、术语表、模板
│       ├── 01-architecture/ … 08-prompts/
│       ├── assets/
│       └── 99-archive/
├── assets/seeds/docs-README.md    # 种子：docs/README.md（含项目专属内容，占位符替换）
└── scripts/
    ├── init-docs.ps1              # 骨架生成 / 校验
    ├── scan-docs.ps1              # 存量盘点（只读，输出分类决策表）
    └── add-frontmatter.ps1        # Front-matter 注入
```

技能包是**发布物**：项目落地的是只读快照，不参与维护。这与"项目内各存一份规范副本"有本质区别——后者可被随手修改，必然分叉。

---

## 二、安装与分发：把规范带到其他项目

规范必须能被复制，否则每个项目都会自己发明一套。**复制容易，同步难**。

### 2.1 从本 GitHub 仓库安装

骨架、种子与脚本内聚为**技能包** `<skill-root>`，从本仓库的 `skills/docs-standard` 获取，不依赖任何特定的分发平台或 AI 宿主。常用安装方式（任选其一）：

1. **复制到 Agent 的技能目录**：把仓库中的 `skills/docs-standard/` 整体复制为所用 Agent 的技能目录，例如：
   - Claude Code：`<home>/.claude/skills/docs-standard/`
   - CodeBuddy：`<home>/.codebuddy/skills/docs-standard/`
   - Cursor：`<project>/.cursor/skills/docs-standard/`
   - WorkBuddy 及其他 Agent：复制到其自身的技能加载目录（如 `<home>/<agent>/skills/docs-standard/`），或 `<project>/skills/docs-standard/` 供本地直接调用
2. **作为 git submodule 引入**（适合多项目共用一个源）：在目标仓库执行 `git submodule add <repo-url> skills/docs-standard`，规范升级时统一更新 submodule 指针。
3. **仅命令行使用**：克隆或下载本仓库后，直接调用 `<skill-root>/scripts/*.ps1`，无需安装到任何 Agent。

安装一次即可在任意项目使用；项目侧落地的是 `docs/` 下的只读快照，技能包本身保持单一来源。

### 2.2 两种使用入口（共用一个源）

| 入口 | 适用场景 | 操作 |
|---|---|---|
| **AI 技能** | 任意项目；唯一能做存量迁移的入口 | 加载技能包，说"给这个项目初始化文档规范" |
| **命令行** | 无 AI 环境、需要确定性结果 | `& "<skill-root>/scripts/init-docs.ps1" -Target <项目根> -Check` |

```powershell
& "<skill-root>/scripts/init-docs.ps1" -Target <项目根> -ProjectName "<项目名>"
```

参数与行为：

- `-Target`：目标项目根目录，默认当前工作目录；`-ProjectName`：用于替换种子中的 `{{PROJECT_NAME}}`，默认取目标目录名。
- **幂等**：已存在且内容一致的文件跳过，**不覆盖任何现有内容**；重复执行只补齐缺失项。
- `-Check`：只校验不写入，逐项比对文件存在性与内容一致性，有问题时返回退出码 2。
- `-Force`：覆盖已存在的规范类文件（不影响种子文件）。
- `-ForceSeeds`：连 `docs/README.md` 一并覆盖。它是种子文件、承载项目自有的模块清单，**默认受保护，覆盖即丢失**。

### 2.3 迁移存量：脚本做不到的部分

脚本只能判断"文件在不在"。存量归位要判断**内容属于哪个模块、是否与其他文档重复、哪些结论该沉淀为 ADR**——这是语义工作，只能由 AI 按规范 §10 决策树与 `<skill-root>/references/落地与迁移参考.md` 执行。

迁移工作流强制分三阶段（**盘点 → 蒸馏 → 归档**），每阶段先出方案、经用户确认再落盘，**禁止自动移动文件**。盘点用 `<skill-root>/scripts/scan-docs.ps1`，front-matter 用 `<skill-root>/scripts/add-frontmatter.ps1`，避免 AI 逐篇读取正文。

### 2.4 长期：定期校验，防止规范分叉

各项目复制到的是规范的**快照**，规范升级后旧项目不会自动跟上。

由**规范维护人每季度手工执行一次**校验：

```powershell
& "<skill-root>/scripts/init-docs.ps1" -Target <各项目根> -Check
```

它会报告"本地 vX.Y / 源 vX.Z，建议同步"，并把被改动的规范类文件一并列出。确认同步后用 `-Force` 覆盖规范类文件。

> **红线：任何项目都不得修改 `00-meta/文档规范.md`。**
> 项目可补充自己的约定，但必须写在 `docs/README.md` 或对应目录的 README 里。
> 一旦允许各项目改规范，就会分裂出 N 个"方言版本"，**比完全没有规范更糟**。

---

## 三、可选增强（按需引入，不要一开始就上）

| 能力 | 说明 | 依赖 |
|---|---|---|
| 静态站点 | MkDocs / VitePress，纯 Markdown 生成带全文搜索的站点 | 不改目录结构，随时可接 |
| 索引生成脚本 | 从 Front-matter 生成 README 交叉视图 | 骨架落地后即可做 |
| 文档腐化看板 | 基于 `last_reviewed` 统计超期文档 | 需运行半年以上数据 |

---

## 四、发布与版本约定

1. **规范版本号**位于 `assets/skeleton/docs/00-meta/文档规范.md` 的 `> **规范版本**：vX.Y` 一行，`init-docs.ps1` 依赖该正则读取版本。
2. **改动规范内容必须 bump 版本号**：新增/删除规则章节 bump 次版本（当前 v1.9 → v1.10）；仅文字润色可不 bump。
3. **bump 之后各项目会报"落后"**，属预期行为；由维护人决定何时通知项目同步。
4. **脚本编码**：`scripts/*.ps1` 含中文字面量，必须保存为 **UTF-8 with BOM**——Windows PowerShell 5.1 在无 BOM 时按 GBK 解析会乱码报错；PowerShell 7 不受影响。
5. **规范正文只放规则**：落地路线、迁移映射、反例清单、安装与分发说明等**工具性/维护性内容**放 `references/` 与本文件，不随骨架分发，避免每次执行都要读。
