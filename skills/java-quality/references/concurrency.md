# 维度：并发（EJ 11 章 + TiJ 并发基础）

## 第一原则
不共享可变状态 > 共享不可变 > 共享可变但正确同步。能不可变就不可变（EJ-17）——不可变对象无需同步。

## 共享与同步
- 共享可变数据必须同步：没有同步，一个线程的修改另一个线程可能永远看不到（EJ-78，TiJ：内存可见性/happens-before）。
- volatile 只保证可见性与禁止重排，不保证原子性；`i++` 用 volatile 仍是错的。
- check-then-act / read-modify-write 复合操作必须原子（AtomicXxx / 锁 / 并发容器）。信号：`if (!map.containsKey(k)) map.put(k, v)`。
- 正确发布：static 初始化器、volatile、final 字段、锁内发布（EJ-82）。
- 线程安全性要写进文档：不可变/线程私有/每调用一份/有锁保护（EJ-82）。信号：类既不文档化也看不出同步策略。

## 锁
- 一个对象一把锁；synchronized 可重入但锁语义按对象区分，synchronized(this) 与方法级锁可能互相无关。
- 避免过度同步（EJ-79）：锁内调用外部/未知代码、锁内做 IO 是两大雷。信号：synchronized 包住整个长方法。
- 死锁防治：固定加锁顺序、缩小临界区、尝试超时（tryLock）。
- 锁对象私有化，别锁可变字段或被外部可获取的对象。

## 工具与框架
- Executor/任务框架优于裸 new Thread（EJ-80）。信号：代码里散落 new Thread。
- 并发工具优于 wait/notify（EJ-81）：BlockingQueue、CountDownLatch、Semaphore、ConcurrentHashMap、CompletableFuture。
- ConcurrentHashMap 而非 Collections.synchronizedMap；CopyOnWriteArrayList 适合读多写少的监听器列表。
- 延迟初始化：静态字段用 holder 惯用法；实例字段用双检锁必须 volatile（EJ-83）。
- 不要依赖线程调度器（sleep"等一等"是竞态遮羞布）（EJ-84）；线程要命名、有界、有拒绝策略。
- SimpleDateFormat/Calendar 非线程安全：静态共享是经典缺陷 → DateTimeFormatter（不可变）或 ThreadLocal。

## 评审高频缺陷清单
双检锁无 volatile ｜ 静态可变 Map/List 无同步 ｜ 锁内 IO/回调 ｜ HashMap 并发写 ｜ 未收敛的 Executor（shutdown 缺失）｜ 异步回调里改共享状态无同步 ｜ volatile 当锁用 ｜ sleep 当同步用。
