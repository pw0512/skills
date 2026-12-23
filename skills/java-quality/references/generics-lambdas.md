# 维度：泛型 / 枚举 / Lambda / 流（EJ 5/6/7 章）

## 泛型
- 禁用原始类型 raw type（`List` 不带参数）（EJ-26）；消除非受检警告再谈类型安全（EJ-27）。
- 列表优于数组：数组协变+运行期具体化 = 类型不安全的根源（EJ-28）。
- 泛型类/方法优先（EJ-29/30）；PECS：生产者 extends、消费者 super（`<? extends T>` 读、`<? super T>` 写）（EJ-31）。
- 泛型与可变参数同用有堆污染风险，标注 @SafeVarargs 且不泄露数组（EJ-32）。
- 需要类型关联的容器 → 类型安全异构容器（TypeToken 模式）（EJ-33）。

## 枚举与注解
- int/字符串常量 → 枚举（EJ-34）；枚举带行为：抽象方法让常量各自实现，替代 switch 分派。
- 永远不用 ordinal 做语义索引，用实例字段（EJ-35）与 EnumSet/EnumMap（EJ-36/37）。
- switch 里的枚举分派若出现在多处 → 状态/策略模式或枚举抽象方法。
- 注解优于命名模式；覆写一律 @Override（EJ-39/40）。

## Lambda 与函数接口
- 匿名类 → lambda（无状态/短小）（EJ-42）；lambda 里 this 指向外围实例，与匿名类不同（TiJ 作用域意识）。
- 方法引用优先于 lambda（更短更语义化）（EJ-43）。
- 优先标准函数式接口：Supplier/Function/Predicate/Consumer/UnaryOperator，别自己造（EJ-44）。
- lambda 保持 1-3 行；复杂逻辑提取方法再用方法引用。

## 流 Stream
- 适用：集合转换、过滤、归约、分组聚合。
- 不适用：需要改外部状态、带副作用、中途 break/异常控制、多步间共享变量。
- 信号与处方：
  - forEach 里修改外部集合/变量 → 违反无副作用原则，退回循环（EJ-46）。
  - 流链 >5 步、嵌套 flatMap 深到难读 → 拆方法或回循环（EJ-45，可读性裁决规则2）。
  - collect 之外还想要懒序列/无限流再考虑 Stream 返回，否则返回 Collection（EJ-47）。
  - 并行流默认不用，IO 密集+大集合实测有收益才用（EJ-48）。
- Objects.requireNonNull 做参数非空断言；Map.getOrDefault/merge/computeIfAbsent 消除手写 if-null 分支。
