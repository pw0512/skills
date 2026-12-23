# 维度：设计模式选用（GoF 定义 + HFDP 判断）

## 设计原则速查（HFDP，模式背后的"为什么"）
封装变化 ｜ 组合优于继承 ｜ 针对接口编程 ｜ 开闭：对扩展开放对修改关闭 ｜ 依赖倒置：依赖抽象 ｜ 单一职责 ｜ 最少知识 ｜ 好莱坞：别调用我们（控制反转）。

## 选用决策流程
1. 找"变化点"：哪个维度未来会变？没有变化点 → 不用模式（HFDP 精神，YAGNI）。
2. 变化点对号入座下表"何时用"；JDK/框架已有实现直接复用（EJ-59）。
3. 现代 Java：策略/命令/观察者/模板方法优先用 lambda/函数接口/事件机制表达，再考虑建类。

## 23 模式速查（意图｜何时用｜JDK/框架实例｜误用警告）

创建型：
- 单例｜全局只需一个的天然唯一资源｜Runtime｜警告：全局可变状态、测试难 → 优先依赖注入
- 工厂方法｜子类/配置决定实例化哪个类｜Calendar.getInstance、LoggerFactory｜单产品等级用这个，别上抽象工厂
- 抽象工厂｜成套配套产品族｜javax.xml.parsers.DocumentBuilderFactory、JDBC Connection 派生对象｜产品不配套就别用，类爆炸
- 原型｜克隆代价低于新建或运行期才知类型｜Object.clone/Cloneable｜浅拷贝陷阱；优先拷贝构造器/静态拷贝工厂（EJ-13）
- Builder｜分步构建多参数复杂对象｜StringBuilder、Stream.Builder｜参数少（<4）别用，record 时代数据类不需要

结构型：
- 适配器｜转换不兼容接口（复用旧接口）｜Arrays.asList、InputStreamReader｜与装饰区分：适配器改接口，装饰不改
- 桥接｜两个独立变化维度解耦｜JDBC Driver（API 与各数据库实现分离）｜先确认真的是两个独立维度
- 组合｜树形"部分-整体"统一处理｜java.awt.Component、DOM Node｜只有真正的层次结构才用
- 装饰｜运行期动态叠加职责｜BufferedInputStream、Collections.unmodifiableList｜层数过多难调试，静态组合直接显式包装
- 外观｜给复杂子系统一个简单入口｜SLF4J 日志门面｜只是简化入口，别在门面里堆业务
- 享元｜大量细粒度对象共享｜Integer.valueOf 缓存、字符串常量池｜先测量内存/创建开销，别为不存在的规模优化（EJ-67）
- 代理｜控制访问：延迟/权限/远程/AOP｜java.lang.reflect.Proxy、Spring AOP｜与装饰区分：代理控制访问，装饰加功能

行为型：
- 策略｜算法可整体替换｜Comparator、RejectedExecutionHandler｜现代写法：函数接口参数，不用建类（EJ-44）
- 模板方法｜骨架固定、步骤可覆写｜HttpServlet.service/doGet、AQS｜Java 8 后优先组合+默认方法/lambda，少用继承骨架（EJ-18）
- 观察者｜一对多状态通知｜Spring ApplicationEvent、各类 Listener｜警告：忘记反注册=内存泄漏；事件风暴难追踪
- 迭代器｜统一遍历不同结构｜Iterator/Iterable｜自定义容器实现 Iterable 即可，别发明新遍历协议
- 命令｜请求对象化：排队/日志/撤销｜Runnable/Callable 提交 Executor｜现代写法：lambda + 队列
- 状态｜行为随内在状态迁移，状态自己知道流转｜订单/工作流状态机｜与策略区分：切换由谁驱动——客户端=策略，状态自身=状态
- 责任链｜请求沿链直到有人处理｜Servlet Filter、Netty Pipeline、拦截器｜必须有末端兜底，否则请求被吞
- 中介者｜集中管理多对象网状交互｜消息中枢、调度中心｜警告：中介者膨胀成上帝类
- 备忘录｜快照与回滚｜事务 savepoint、编辑器 undo｜注意快照的存储成本与敏感数据
- 访问者｜稳定结构 × 多变操作｜ElementVisitor、AST 工具｜结构常变就别用；双分派可读性差
- 解释器｜小型文法求值｜Pattern（正则近亲）、SpEL｜实际项目极少需要，优先现成引擎

## 与 OOP 原则的关系
模式 = 针对特定变化点的、已被验证的组合/接口方案。反过来说：**为模式而模式是坏味道**——评审中"只有一层实现却建了 Factory+Impl+接口"即属此列。
