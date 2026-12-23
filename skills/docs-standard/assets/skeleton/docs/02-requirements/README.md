---
title: 02-requirements 目录说明
module: docs-governance
type: meta
status: active
---

# 02-requirements — PRD 与需求澄清

**回答的问题**：我们要做什么、为什么做？（阶段性）

## 放这里

- PRD、需求说明、验收标准
- 业务规则与口径澄清记录（含"确认人"）
- 需求相关的存量数据处理要求

## 不放这里

| 内容 | 应放 |
|---|---|
| 实现方案、表结构设计、类清单 | `../03-design/` |
| 接口字段定义 | `../04-api/` |
| 已结案的历史需求稿 | `../99-archive/` |

## 命名

- `YYYY-MM-DD-<主题>.md`，如 `2026-09-03-订单导出.md`
- **日期前缀用于 `02-requirements/` 与 `07-releases/`**：这两类是时效性文档，日期用于排序与追溯

## 结案规则（重要）

需求结案后 **30 天内**必须完成两件事：

1. 把有长期价值的结论**蒸馏**进 `../03-design/<module>.md`（合并去重，而非复制）；
2. 本目录的原稿标 `status: archived`，或整体 `git mv` 进 `../99-archive/`。

> 不做这一步，本目录会退化成"需求坟场"——这正是按日期建目录最容易掉进的坑。

## 模板

[`../00-meta/templates/prd.md`](../00-meta/templates/prd.md)
