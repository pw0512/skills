---
name: docs-standard
description: 按文档规范建目录骨架、写新文档、更新已有文档，并把存量历史文档按规范归位（迁移）。当需要为项目初始化 docs/ 目录骨架，把散落在日期目录或放错位置的历史文档归位，需求结案后做结论蒸馏与归档，或新建/修改一篇需求、设计、接口、决策、操作类文档并希望它落在正确的目录、用对模板、字段齐全时使用。适用于任何代码仓库，尤其适合文档散落在日期目录、文档与代码脱节的项目。
---

# 文档规范

把文档按统一规范落在正确的位置、用对模板、保持长期准确。

> **`<skill-root>` = 技能包根目录，即本 `SKILL.md` 所在目录**（等同于骨架规范中所称的「技能包」）。
> 规范全文在 `<skill-root>/assets/skeleton/docs/00-meta/文档规范.md`（§1–§11 是规则 SSOT）——
> **中度 / 重度任务执行前先读它；轻量任务不必读**，规则要点已在本文件内。

---

## 独立使用 / 快速开始

适用于任何 Agent 与任何项目，无宿主专属依赖；下文 `<skill-root>` 均指本 `SKILL.md` 所在目录。

1. **安装**：把本目录（含 `SKILL.md`、`assets/`、`scripts/`、`references/`、`MAINTAINER.md`）整体复制到所用 Agent 的技能目录，例如 `<agent-home>/skills/docs-standard/`；也可将本仓库作为 git submodule 引入，或直接从命令行调用本目录的脚本。
2. **初始化骨架**（在项目根目录执行）：

   ```powershell
   & "<skill-root>/scripts/init-docs.ps1" -Target . -ProjectName "<项目名>"
   ```

   Windows 用 `powershell`，Linux / macOS 用 `pwsh`。幂等；重复执行只补齐缺失项，不覆盖已有内容。
3. **自检（只读）**：

   ```powershell
   & "<skill-root>/scripts/init-docs.ps1" -Target . -Check
   ```

   退出码 0 表示一致，2 表示有缺失或内容差异。
4. **无 PowerShell 回退**：逐字节复制 `<skill-root>/assets/skeleton/docs/**` 到项目 `docs/`，再把 `<skill-root>/assets/seeds/docs-README.md` 复制为 `docs/README.md` 并将其中的 `{{PROJECT_NAME}}` 替换为项目名；**不要改写任何骨架文件的内容**。

---

## 任务分级（**先做这一步**，直接决定开销）

接到任务先判断档位，并在回复开头用**一行**说明（便于用户纠正）：

| 档位 | 典型任务 | 读取范围 | 预期消耗（token） |
|---|---|---|---|
| **轻量** | 单篇文档改几行、补字段说明、同步一个接口变更、改错别字 | **只读目标文件**（必要时加那 1 个代码文件） | 15–30K |
| **中度** | 新增一篇文档、改 2–3 篇关联文档、批量补 Front-matter | 目标文件 + 直接相关文档 + 1 个模板 | 40–100K |
| **重度** | 初始化骨架、存量迁移、批量归位、需求结案归档、文档结构审核 | 按「三、建骨架」「五、迁移」「六、结案归档」的流程 | 100K+ |

### 轻量模式：明确**不要做**的事

判定为轻量后，以下动作一律不做——它们是上下文从 30K 涨到 100K 的主因：

- ❌ 不读 `<skill-root>/assets/skeleton/docs/00-meta/文档规范.md`（规则要点见下方「轻量模式仍要守的底线」与「一、写文档」第 3 条）
- ❌ 不读 `docs/README.md` §3 模块清单
- ❌ 不列 `docs/**` 目录树，不"顺带了解一下项目文档结构"
- ❌ 不打开除目标文件外的任何文档，包括"看起来相关"的那几篇
- ❌ 改完不去更新 README 索引（单篇小改不改变模块归属）
- ⚠️ 必须核实时只读**那一个**代码文件，不扩大范围

### 轻量模式仍要守的底线

不读规范 ≠ 不守规范。以下三条必须遵守，依据就在本文件：

1. 文件名用**中文主题名**，不带日期、不带类型后缀
2. Front-matter 必填 `title` / `module` / `type` / `status`；`last_reviewed` **只写给活文档**（architecture / design / api / guide）
3. 只改需要改的内容，**不顺手重构、不补充无关章节**

> 若执行中发现影响面确实超出轻量（如需同步 3 篇以上文档），**先停下来说明、由用户决定是否升级**——不要自行扩大范围。

---

## 读取纪律（适用于所有档位）

| 不要读 | 原因与替代做法 |
|---|---|
| `<skill-root>/assets/skeleton/**` 中**除规范与当前要用的那 1 个模板**以外的任何文件 | 其余骨架是**逐字节复制**，无需理解内容；用 `init-docs.ps1` 复制，或纯复制不加阅读 |
| `<skill-root>/scripts/*.ps1` 的源码 | 参数与用法见下方「脚本」一节；读了也不会改变调用方式 |
| 迁移时所有历史文档的正文 | 判断归属只需读**首行标题**。用 `scan-docs.ps1` 输出决策表，**只有需要蒸馏改写的少数几篇**才读全文 |
| `<skill-root>/MAINTAINER.md`、`<skill-root>/references/**` | 仅在维护技能包、执行存量迁移或结构审查时才读 |

其余原则：确定性工作交给脚本；一次任务只读"必需的那几篇"。

## 何时使用

| 用户说什么 | 走哪个工作流 | 档位 |
|---|---|---|
| "帮我写一篇 xxx 的设计文档 / 需求 / 接口说明 / 操作手册" | **一、写文档** | 中 |
| "更新一下 xxx 文档"、"接口改了同步文档" | **二、改文档** | 轻 / 中 |
| "给这个项目初始化文档规范" | 三、建骨架 | 重 |
| "检查一下文档结构" | 四、自检 | 重 |
| "把这些历史文档按规范归位" | 五、迁移（可选） | 重 |
| "这个需求结案了，归档一下" | 六、结案归档 | 重 |

**不适用**：纯业务代码开发。

---

## 脚本

| 脚本（均在 `<skill-root>/scripts/`） | 用途 | 用法 |
|---|---|---|
| `init-docs.ps1` | 骨架生成与自检，**幂等** | `-Target <项目根> -ProjectName "<项目名>"`；加 `-Check` 只校验不写入（退出码 2 = 有缺失或差异），`-Force` 覆盖规范类文件，`-ForceSeeds` 才覆盖 `docs/README.md` |
| `scan-docs.ps1` | 存量盘点，**只读** | `-Target <项目根>`；可选 `-Path <文档根目录>`（默认 `docs`）、`-Csv`（CSV 输出）、`-IncludeStandard`（含 `00-meta/` 与 README）；输出「路径 / 行数 / FM / module / type / status」决策表与每篇首行 H1 标题 |
| `add-frontmatter.ps1` | 单篇 Front-matter 注入 | `-Target <项目根> -Path docs/xx.md -Title <标题> -Module <slug> -Type <type> -Status <status>`；`last_reviewed` 由 `-Type` 自动判定（仅活文档写入）；已有 Front-matter 时默认跳过，加 `-Force` 才覆盖 |

- 都需 PowerShell：Windows 自带 Windows PowerShell 5.1；Linux / macOS 需 PowerShell 7（命令是 `pwsh`）。
- 没有 PowerShell 时不要卡住：改为逐字节复制 `<skill-root>/assets/skeleton/**`，再按 `<skill-root>/assets/seeds/docs-README.md` 生成 `docs/README.md`（替换其中的 `{{PROJECT_NAME}}`）。
- 脚本含中文字面量，必须保存为 UTF-8 with BOM。

---

## 一、写文档

1. **先定放哪。** 读规范 §5（命名规范）与 §10（决策树）。
   位置由**这篇内容回答的问题**决定，不由用户给的标题决定——用户说"设计文档"，内容若在讲"为什么选 A 不选 B"，就该进 `06-decisions/`。
2. **取对应模板**（在 `<skill-root>/assets/skeleton/docs/00-meta/templates/`）：

   | 目标目录 | 模板 |
   |---|---|
   | `02-requirements/` | `prd.md` |
   | `03-design/` | `design.md` |
   | `04-api/` | `api.md` |
   | `05-guides/` | `runbook.md` |
   | `06-decisions/` | `adr.md` |
   | `01-architecture/` | 无专用模板，按 `design.md` 的结构裁剪 |

3. **落地时必须做六件事**：
   - **删掉模板顶部以 `> 使用说明：` 开头的整段引用块**——那是模板的说明，不是文档内容
   - 补全 Front-matter 必填字段：`title` / `module` / `type` / `status`
   - `last_reviewed` **只写给活文档**（`01-architecture` / `03-design` / `04-api` / `05-guides`），填**今天**；
     `02-requirements` / `06-decisions` / `07-releases` / `08-prompts` / `00-meta` **一律不写**（见规范 §6）
   - **Front-matter 里不留空值**：用不到的可选字段（`since` / `requirement` / `related_code` / `superseded_by`）
     **整行删掉**，不要留成 `related_code:` 后面什么都没有——空值在 YAML 里是 `null`，会让不少编辑器的解析失败
   - 文件名按 §5.2：**中文主题名**、**不带日期**（`02-requirements/` 与 `07-releases/` 除外）、**不带类型后缀**（不要 `xxxAPI.md`）；
     英文 slug 只用于 `module` 字段
   - `module` 取值必须与代码对齐，不确认就去读代码（见「三、建骨架」步骤 3），**不要编造**
4. **内容不要编造**。涉及表结构、状态机、接口字段、类名时，读代码确认后再写；读不到就明确标注为待确认，不要用看起来合理的表述填充。
   文档与代码不一致时（常见于"开发计划"类历史文档），按**代码实际**修正文档，并在文中注明依据。
5. 落地后在 `docs/README.md` §3 登记该模块（若尚未登记）。

---

## 二、改文档

1. **先找全受影响的文档**——一次改动往往不止一篇：

   | 改了什么 | 要同步的文档 |
   |---|---|
   | 接口 / 字段 | `04-api/`，通常还要 `03-design/` |
   | 表结构 / 状态机 | `03-design/` |
   | 业务口径 / 关键决策 | `03-design/`，并在 `06-decisions/` **新增**一条 ADR |
   | 部署 / 上线步骤 | `05-guides/` |

2. **改完逐项确认**：
   - 内容与代码一致；不确定就读代码，**不要凭记忆改文档**
   - `last_reviewed`：**只有确认全文仍然准确时才更新为今天**。只改了一小段、其余部分没把握，就不要动它
   - 其他文档里对这篇的引用是否还成立

3. **不要做的**：
   - **不要就地改写 ADR**。决策变了要新建一条 ADR，在**旧**那条写 `superseded_by: 06-decisions/NNNN-<标题>.md`（相对路径）并把 `status` 改为 `deprecated`
   - **不要删除文档**。过时了标 `status: deprecated` 并在文末写明取代者
   - 不要把一篇文档拆成按需求命名的新文档——一个模块只保留一份活文档

---

## 三、建骨架

> 每个项目做一次。

1. 读规范（§1–§11）。
2. **优先用脚本**，确定性内容不要靠手写：
   ```powershell
   & "<skill-root>/scripts/init-docs.ps1" -Target <项目根> -ProjectName "<项目名>"
   ```
   幂等。`docs/README.md` 含项目自有的模块清单，脚本默认保护，**不要加 `-ForceSeeds`**。
3. **主动填好项目专属内容**——这是唯一需要动脑的部分，不要甩回给用户：
   - 扫项目源码中的模块入口（如 Java 仓库的 `controller/` 与 `service/`，其他技术栈按对应目录与类名聚类），聚类出模块清单（大仓库用子代理扫描，避免占满主上下文）
   - 写入 `docs/README.md` §3（模块清单与交叉视图合并在这一张表里）
   - 模块标识与代码入口都要来自实际代码
4. 汇报新增了哪些文件、填了哪些模块。

---

## 四、自检（辅助）

```powershell
& "<skill-root>/scripts/init-docs.ps1" -Target <项目根> -Check
```

只读，逐项比对骨架源与项目的存在性与内容一致性，并报告规范版本差异。偶尔跑一次即可。

> `-Check` 报"内容不一致"时：属项目补充的内容就保持现状；确认应同步规范版本的，用 `-Force` 覆盖**规范类**文件。

---

## 五、迁移（可选，一次性）

把历史文档按规范归位。依据规范 §10 决策树与 `<skill-root>/references/落地与迁移参考.md`，**分三阶段（盘点 → 蒸馏 → 归档），每阶段先出方案、经确认再落盘**；低开销执行路径细分为以下 6 步（避免逐篇读正文）：

| 步 | 动作 | 工具 | 读什么 |
|---|---|---|---|
| 1 | 盘点 | `scan-docs.ps1` | 只读**脚本输出的表** |
| 2 | 分类决策 | — | 规范 §10 决策树 + 迁移映射表 |
| 3 | 归位 | `git mv` 批量命令 | 不读 |
| 4 | 补 Front-matter | `add-frontmatter.ps1` | 不读（标题取首行） |
| 5 | 蒸馏（仅少数需要合并/改写的） | — | 只读**那几篇**全文 |
| 6 | 登记 `docs/README.md` §3 | — | 不读 |

约束：

- **禁止自动移动文件**；归档必须 `git mv`，保留历史。
- **先蒸馏、再归档**：长期结论先并入 `03-design/` / `04-api/` / `06-decisions/`，原目录才进 `99-archive/`。
- **不是所有错位都要归档**：目录命名不规范、文件可一一对应时，直接 `git mv` 到规范目录，不产生归档批次。
- **分批**：存量超过 10 篇时按 4–5 篇一批推进。
- 关键口径拆成 ADR（`06-decisions/NNNN-<标题>.md`，四位全局递增序号）。
- **批量文件操作后必须回读验证**：同一批并行编辑同一文件会互相覆盖，逐条改、改完确认落盘。

---

## 六、结案归档

`02-requirements/` 的 PRD、已完成的设计稿等阶段性文档，结案后按规范 §7 完成流转：

| 步 | 动作 |
|---|---|
| 1 | **蒸馏**：把长期有效的结论**合并去重**进 `03-design/<模块>.md`（口径决策拆成 `06-decisions/NNNN-*.md`），**不是复制** |
| 2 | **降级**：原稿标 `status: archived`，或整体 `git mv` 进 `99-archive/`（保留原目录名，禁止删了重加） |
| 3 | **登记**：在 `99-archive/README.md` 的「当前归档」表补一行（来源批次 / 归档日期 / 已蒸馏至） |
| 4 | **引用检查**：确认没有活文档仍在引用被归档的路径 |

约束：

- **先蒸馏、再归档**——未蒸馏就归档等于知识丢失，归档区会变成"数据坟场"。
- 归档区**只读**：发现错误也不改归档件，改对应的活文档。
- 时限：需求结案后 **30 天内**（见 `02-requirements/README.md`）。
- 活文档里的 `requirement:` 字段**保留**，它是指向历史的追溯链，不因归档而失效。

---

## 七、约定

1. 骨架文件（`<skill-root>/assets/skeleton/**`）逐字节落地，**不要改写内容**。
2. 项目不得修改 `00-meta/文档规范.md`；项目自己的约定写在 `docs/README.md` 里。
3. Front-matter 只用规范 §6 定义的字段，不要自行增加。
4. 文档是否提交、何时提交，由开发者自己决定——本技能只负责文档本身。

---

## 八、资源

| 路径（相对 `<skill-root>`） | 用途 | 是否必读 |
|---|---|---|
| `assets/skeleton/docs/00-meta/文档规范.md` | 规范全文（§1–§11 规则 SSOT） | **中度 / 重度必读；轻量不读** |
| `assets/skeleton/docs/00-meta/templates/` | 5 份文档模板（prd / design / api / adr / runbook） | 写文档时取**当前那 1 份** |
| `assets/skeleton/**` | 其余骨架原文，逐字节复制 | **否，不要读内容** |
| `assets/seeds/docs-README.md` | 含项目专属内容的种子（占位符替换） | 无 PowerShell 时才读 |
| `scripts/init-docs.ps1` | 骨架生成与自检 | **否，不要读源码** |
| `scripts/scan-docs.ps1` | 存量盘点（只读，输出决策表） | **否** |
| `scripts/add-frontmatter.ps1` | Front-matter 注入 | **否** |
| `references/落地与迁移参考.md` | 落地路线、迁移约束、反例清单、迁移映射表 | 仅迁移/审查时 |
| `MAINTAINER.md` | 安装与分发、发布与版本约定 | 仅维护技能包时 |

> 脚本含中文字面量，必须保存为 UTF-8 with BOM——Windows PowerShell 5.1 在无 BOM 时按 GBK 解析会乱码报错；PowerShell 7 不受影响。
