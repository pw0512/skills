---
title: <决策标题>
module: <module-slug>
type: adr
status: active
since: <YYYY-MM>
---

# ADR-NNNN：<决策标题>

> 使用说明：本模板用于 `06-decisions/`，命名 `NNNN-<标题>.md`（四位序号，全局递增）。
> **ADR 只增不改**：决策变了不要改原文——新建一条 ADR，在**本条**写 `superseded_by: NNNN`，并把 `status` 改为 `deprecated`。
> `status` 取值同规范 §7：`draft` / `active` / `deprecated` / `archived`。

- **日期**：<YYYY-MM-DD>

## 一、背景与问题

<在什么背景下，必须做出什么选择？约束条件是什么（技术、成本、工期、存量数据）？>

## 二、备选方案

| 方案 | 描述 | 优点 | 缺点 |
|---|---|---|---|
| A | | | |
| B | | | |

## 三、决策

<选择哪个方案，一句话结论。>

## 四、理由

1. <为什么是这个方案>
2. <权衡了什么，放弃了什么>

## 五、后果

- **正面影响**：
- **负面影响 / 需要接受的代价**：
- **后续待办**：

## 六、引用

- 需求：`02-requirements/<...>.md`
- 设计：`03-design/<module>.md`
- 相关代码：`main/.../XxxServiceImpl.java`
