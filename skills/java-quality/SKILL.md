---
name: java-quality
description: Java/OOP 代码质量与设计模式知识库（Effective Java、Java编程思想、GoF、Head First 设计模式四书提炼）。编写、修改、评审或重构 Java 及其他面向对象代码，讨论对象与类设计、方法与 API、泛型/枚举/Lambda/Stream、并发、GoF 23 种设计模式、坏味道与重构、最佳实践，或提到 EJ-n 等四书条款时使用。
---

# Java/OOP 代码质量（四书提炼）

知识来源定位（引用标注格式）：
- `EJ-n` = Effective Java 第3版第 n 条（Java 专项条款）
- `TiJ` = Java编程思想（概念根基：引用语义/初始化顺序/多态机制）
- `GoF` = 设计模式（23 模式权威定义）
- `HFDP` = Head First 设计模式（何时用/不用模式的判断 + 设计原则）

## 何时使用与快速开始

编写、修改、评审或重构 Java / OOP 代码时使用。按需加载：先读本文件，再按场景只加载下表中的 1 个文件（路径相对本 skill 根目录）；命中评审信号后需要展开理由时，才回查对应维度文件的相关小节，不要一次通读全部 reference。

**A. 写/改代码**：按"正在写的东西"只加载 1 个维度文件。
**B. 代码评审**：只加载 `references/review-signals.md`；命中信号后，如需展开理由再按标题回查对应维度文件的相关小节。
**C. 重构现有代码**：加载 `references/review-signals.md` 作为工作清单，按"信号→处方"逐条处理；一次只处理一类信号，改完跑测试再下一类。

适用范围：非 Java 的 OOP 项目只用 HFDP/GoF 原则、`references/patterns.md` 与 `references/review-signals.md` 的通用行，跳过所有 EJ-n 及 Java 语法专项条目。若项目是牛刀/JUSTEP 低代码后端，平台专属约定（生成物边界、`CommonResponse`、MyBatis-Plus 红线等）以 `niudao-backend` skill 为准；本 skill 仅提供通用 Java/OOP 规范，不依赖该 skill。

| 正在做的事 | 加载 |
|---|---|
| 设计类/接口/继承体系/equals | references/objects-classes.md |
| 定义方法/公开API/异常处理 | references/methods-api.md |
| 泛型/枚举/lambda/流 | references/generics-lambdas.md |
| 多线程/共享可变状态 | references/concurrency.md |
| 想用或被要求用设计模式 | references/patterns.md |
| 评审代码 | references/review-signals.md |

## 冲突裁决（优先级从高到低）
1. 项目/团队既有规范与惯例
2. 可读性 > 聪明：模式为"变化"服务，没有变化点就不引入模式（HFDP 核心精神，YAGNI）
3. 正确性 > 性能微优化
4. 新特性优先于旧样板，但先探测版本：动手前查 pom.xml / build.gradle / 既有语法确定项目 Java 版本；低版本项目不给新特性建议，或明确标注「需升级才可用」（EJ 部分条款在 record 时代可简化）

## 核心速查（Top 10，最高频）
1. 组合优于继承；继承只用于"is-a"且必须为继承而设计（EJ-18/19）
2. 针对接口编程；接口优于抽象类（HFDP/GoF，EJ-20）
3. 不可变类优先：天生线程安全、可自由共享（EJ-17）
4. 多参数构造器 → 静态工厂 + Builder（EJ-1/2）
5. 找到会变化的部分封装起来，其余不动（HFDP 开篇原则）
6. 依赖倒置：高层与低层都依赖抽象（GoF）
7. 最小访问性 + 最少知识：类和成员尽量私有，只和直接朋友说话（EJ-15，HFDP）
8. 覆写 equals 必覆写 hashCode（EJ-11）
9. 返回空集合/Optional，不返回 null（EJ-54/55）
10. 并发第一原则：不共享可变状态；能不可变就不可变

## 产出约束
- 评审意见格式（独立定义，无需外部工具）：`文件:行号｜级别(blocker/major/minor，可选)｜触发的原则/条款｜问题｜修复建议`；分级标准与示例见 `references/review-signals.md`
- 写代码时应用了某原则，对话里不复述原则出处，除非用户问
