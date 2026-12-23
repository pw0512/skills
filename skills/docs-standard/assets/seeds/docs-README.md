---
title: 项目文档索引
module: docs-governance
type: meta
status: active
---

# {{PROJECT_NAME}} 文档索引

> 本页是本仓库文档的**唯一入口**。
> 目录规范见 [`00-meta/文档规范.md`](00-meta/文档规范.md)。

---

## 一、推荐阅读路径

| 我是谁 / 我要做什么 | 从这里开始 |
|---|---|
| 新人，第一次接触本项目 | `01-architecture/` |
| 前端，要对接某模块接口 | §3 交叉视图 → 对应模块的 `04-api/` 文档 |
| 运维，要部署 / 上线 / 排障 | `05-guides/` |
| 想知道某个设计为什么这么定 | `06-decisions/` |
| 要新建一篇文档，不确定放哪 | [`00-meta/文档规范.md`](00-meta/文档规范.md) §10 决策树 |


---

## 二、目录地图

```
docs/
├── README.md                 ← 本页：唯一入口
├── 00-meta/                  规范 / 术语表 / 模板
├── 01-architecture/          架构与模块划分
├── 02-requirements/          PRD / 需求澄清
├── 03-design/                详细设计（按模块）★ 核心目录
├── 04-api/                   接口契约 + 联调对接
├── 05-guides/                使用 / 运维 / 排障
├── 06-decisions/             ADR，NNNN-标题.md，只增不改
├── 07-releases/              发布说明
├── 08-prompts/               AI / Agent 提示词
├── assets/                   图片与附件集中存放
└── 99-archive/               已结案的批次文档，只读
```

> **每个一级目录都自带 `README.md`，说明"放什么 / 不放什么 / 怎么命名"。**
> 不确定一篇文档该放哪时，先读对应目录的 README。

---

## 三、模块清单与文档交叉视图

> **这里是本项目模块清单唯一的维护处。** 新增模块时补一行，`module` 取值要与文档 Front-matter 的 `module` 字段一致。
> 一篇文档属于哪个模块由内容决定，与它放在哪个目录无关。

| 模块 `module` | 代码入口 | 设计 | 接口 | 状态 |
|---|---|---|---|---|
| `example-module` | `ExampleController` | `03-design/example-module.md` | `04-api/example-module.md` | active |

---

## 四、维护约定

1. **新增或移动文档后，在本页 §3 登记**。
2. **Front-matter 必填字段**：`title` / `module` / `type` / `status`；活文档（定义见 [`00-meta/术语表.md`](00-meta/术语表.md)）另需 `last_reviewed`。
3. **接口变更同步 `04-api/`**。
4. 文档只废弃、不删除：标 `status: deprecated` 并写明 `superseded_by`。
5. 完整规则见 [`00-meta/文档规范.md`](00-meta/文档规范.md)；不确定一篇文档放哪时，查该文件 §10 决策树。

---

## 五、初始化待办

- [ ] 填写 §3 的模块清单与交叉视图
- [ ] 把已有历史文档按 [`00-meta/文档规范.md`](00-meta/文档规范.md) §10 决策树归位
