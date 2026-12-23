---
title: <模块名称>
module: <module-slug>
type: design
status: draft
since: <YYYY-MM>
last_reviewed: <YYYY-MM-DD>
requirement: 02-requirements/<YYYY-MM-DD-主题>.md
related_code:
  - main/service/impl/XxxServiceImpl.java
---

# <模块名称> 详细设计

> 使用说明：本模板用于 `03-design/`，**一个模块一份活文档**，长期复用同一路径、持续演进，不按需求另起文件。
> 命名：**中文主题名**，如 `03-design/订单同步.md`；英文 slug 只用于 Front-matter 的 `module` 字段（与代码模块名对齐）。
> 文件名不带日期、不带"设计文档"后缀。

## 1. 模块职责

- **负责什么**：
- **不负责什么**：
- **上下游依赖**：

## 2. 领域模型

| 表 / 实体 | 说明 | 关键字段 |
|---|---|---|
| | | |

> 状态机、枚举、数据来源区分（如 `data_source`）在此明确取值与流转。

## 3. 关键流程

### 3.1 <流程名>

```mermaid
sequenceDiagram
    participant U as 用户
    participant C as Controller
    participant S as Service
    participant D as DB
    U->>C: 请求
    C->>S: 业务处理
    S->>D: 落库
```

- **触发条件**：
- **幂等性**：
- **异常与补偿**：

## 4. 关键决策

| 决策 | 结论 | 见 |
|---|---|---|
| | | `06-decisions/NNNN-*.md` |

## 5. 实施要点

- 涉及类：`main/.../XxxServiceImpl.java`
- 涉及 SQL：`src/main/sql/...`
- 兼容性与灰度：

## 6. 关联文档

- 需求：`02-requirements/<...>.md`
- 接口：`04-api/<module>.md`
- 运维：`05-guides/<...>.md`

## 变更记录

| 日期 | 变更 | 需求来源 |
|---|---|---|
| | | |
