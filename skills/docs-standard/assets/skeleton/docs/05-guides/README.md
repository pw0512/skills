---
title: 05-guides 目录说明
module: docs-governance
type: meta
status: active
---

# 05-guides — 使用、运维与排障

**回答的问题**：怎么用、怎么跑、怎么修？（面向操作，可被逐步照做）

## 放这里

- 部署、上线、发版流程
- 数据模型变更的手动执行清单（DDL / DML Runbook）
- 环境搭建、本地启动、常见问题排查
- 定时任务、对账脚本的执行说明

## 不放这里

| 内容 | 应放 |
|---|---|
| 原理与设计说明 | `../03-design/` |
| 架构层面的部署拓扑 | `../01-architecture/` |

## 命名

- `<主题>.md`，如 `数据库变更手动执行清单.md`、`部署手册.md`
- 可用 `runbook-<主题>.md` 明确"照做型"文档

## 要求

> Runbook 必须**可被逐步照做**，包含：前置条件、影响范围、操作步骤、**验证方法**、**回滚方案**。
> 只写原理、不写验证与回滚的，退回 `03-design/`。

## 模板

[`../00-meta/templates/runbook.md`](../00-meta/templates/runbook.md)
