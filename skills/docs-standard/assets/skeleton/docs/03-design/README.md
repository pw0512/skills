---
title: 03-design 目录说明
module: docs-governance
type: meta
status: active
---

# 03-design — 详细设计（按模块）

**回答的问题**：某个模块具体怎么做？（长期维护，**本方案的核心目录**）

## 放这里

- 领域模型、表结构、状态机
- 关键流程（时序图）、幂等与异常补偿
- 实施要点：涉及类、涉及 SQL、兼容性

## 不放这里

| 内容 | 应放 |
|---|---|
| 接口字段定义 | `../04-api/` |
| 单个决策的来龙去脉 | `../06-decisions/` |
| 部署与排障步骤 | `../05-guides/` |
| 需求背景 | `../02-requirements/` |

## 命名（关键规则）

- **中文主题名**，如 `03-design/订单导出.md`
- 英文 slug 只用于 Front-matter 的 `module` 字段，与代码模块名对齐：
  `module: order-export` ↔ `main/controller/OrderExportController.java`
- **一个模块一份活文档，永久复用同一路径**，持续演进
- ❌ 不要按需求另起文件（如 `订单导出_开发计划.md`），那正是知识被切碎的原因

## 与需求的关系

需求文档是"一次性输入"，本目录是"长期沉淀"。
一次需求可能同时修改多个模块文档；一个模块文档会累积多次需求——**这是正常且期望的状态**。

## 模板

[`../00-meta/templates/design.md`](../00-meta/templates/design.md)
