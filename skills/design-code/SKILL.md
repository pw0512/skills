---
name: design-code
description: 高质量工程编码规范，涵盖 SOLID 与分层职责、事务与幂等、异常分类、日志、性能优化、异步、SQL 安全与常见设计模式。编写新代码、Code Review、重构或从设计文档实现代码时使用。
---

# 高质量工程编码设计规范

## 何时使用与快速开始

编写新代码、做 Code Review、重构或按设计文档落地实现时，使用本技能。本规范独立于任何项目框架或工作流，具体工具类名以项目内统一约定为准。

**快速开始**：
1. 先按 [分层职责](#分层职责必须遵守) 拆分 Controller / Service / Repository，再按 [方法拆分](#方法拆分强烈建议) 保持主流程扁平
2. 涉及状态、并发或写库时检查 [事务](#事务)、[幂等](#幂等) 与 [异常](#异常)
3. 提交前对照 [典型错误对照清单](#典型错误对照清单) 逐项自查
4. 排查慢查询、日志缺失或异步上下文丢失时，分别看 [五、性能](#五性能)、[六、日志](#六日志)、[七、异步](#七异步)
5. 想看完整落地示例，直接读 [实战案例：订单状态流转](#实战案例订单状态流转)
6. 接口 URL、HTTP 状态码与响应体细则见 design-api 技能

找到你的场景，也可直接跳转到对应章节：

| 场景 | 直接跳到 |
|------|----------|
| 写新接口，不知道 Controller/Service/Repository 怎么分工 | [一、架构原则 → 分层职责](#分层职责必须遵守) |
| 接手一个 300 行的 Service 方法，想拆分 | [三、代码质量 → 方法拆分](#方法拆分强烈建议) |
| Code Review 时，不确定某段代码是不是坑 | [典型错误对照清单](#典型错误对照清单) |
| 排查线上慢查询 / 内存高 | [五、性能](#五性能) |
| 线上偶发报错没日志，定位不到问题 | [六、日志](#六日志) |
| 多人同时操作同一条记录，数据被覆盖 | [四、健壮性 → 幂等](#幂等) |
| 用 `@Async` 或开线程，TraceId 丢了 | [七、异步](#七异步) |
| SQL 拼接报安全风险 / 排序字段不能写死 | [八、SQL 安全](#八sql-安全) |
| 代码里到处是 `status == 1` / `"admin"` 字符串 | [九、常量与配置](#九常量与配置) |
| if-else 分支越来越多，想重构 | [十、设计模式原则](#十设计模式原则) |
| 想看一个完整案例，从需求到代码 | [实战案例：订单状态流转](#实战案例订单状态流转) |
| 想知道某个坑怎么解决 | [常见问题速查（FAQ）](#常见问题速查faq) |

---

## 一、架构原则

> **适用场景**：设计新模块、选择分层方案、决定接口与实现关系

### SOLID
- **SRP**: 每个类/方法只做一件事
- **OCP**: 对扩展开放，对修改封闭
- **LSP**: 子类可无缝替换父类
- **ISP**: 接口精简，按需拆分
- **DIP**: 依赖抽象，面向接口编程

### 分层职责（必须遵守）

> **适用场景**：新需求开发、Code Review 时检查各层职责是否正确

| 层 | 允许 | 禁止 |
|----|------|------|
| **Controller / Handler** | 参数校验、调用 Service、组装响应 | 业务逻辑、数据库操作、数据转换 |
| **Service / UseCase** | 业务逻辑、事务管理、调用 Repository | 直接操作 HttpServletRequest/Response |
| **Repository / Mapper / DAO** | 数据访问、SQL 映射 | 业务逻辑 |

**命名约定**：
- Service 接口 + 实现类分离（如 `I{Entity}Service` → `{Entity}ServiceImpl`，或 `{Entity}Service` → `{Entity}ServiceImpl`，项目内保持一致即可）
- 查询统一使用查询构造器模式 + 私有方法封装动态条件（避免链式 if-null 臃肿）

---

## 二、统一响应与工具库

> **适用场景**：定义接口响应格式、写 Service 查询方法、做对象拷贝

### 响应封装

统一使用项目内的标准响应包装类，所有接口返回一致的 JSON 结构（`code` / `message` / `data`），函数名与类名按项目约定：

```
success(data)             // 200 - 成功
success("msg", data)      // 200 - 带消息
failed("msg")             // 业务失败（400 / 422，由全局异常处理器映射）
failedWithConflict("msg") // 状态冲突（409）
serverError()             // 服务器错误（500）
```

响应体字段约定与 HTTP 状态码映射见 design-api 技能。

- 对象拷贝：使用项目统一的对象映射工具（如 BeanUtils / MapStruct / ModelMapper）
- 判空：使用项目统一的判空工具（如 StringUtils / ObjectUtils / CollectionUtils）
- JSON：使用项目统一的 JSON 库（如 Jackson / Gson / Fastjson）

### 查询构造器模式（通用）

```java
// ✅ 标准：Lambda 查询构造器 + 私有方法封装动态条件
LambdaQueryWrapper<Entity> w = new LambdaQueryWrapper<>();
addConditionIfPresent(w, Entity::getField, value);

// ✅ 批量操作：避免循环逐条查询
List<Long> ids = items.stream().map(Item::getId).collect(toList());
List<Entity> list = repository.findByIds(ids);  // 批量查询，非循环单查
```

| 语言/框架 | 对应查询构造器 |
|-----------|---------------|
| Java / MyBatis-Plus | `LambdaQueryWrapper` |
| Java / JPA | `Specification` + `CriteriaBuilder` |
| C# / EF Core | `IQueryable` + LINQ |
| Go / GORM | `db.Where()` 链式调用 |
| Python / SQLAlchemy | `session.query().filter()` |

---

## 三、代码质量

> **适用场景**：写新方法、重构老代码、Code Review 检查代码可读性

### 方法拆分（强烈建议）
- 方法保持简短（建议 ≤50 行），超长按步骤拆分为含义明确的私有方法
- 卫语句优先，尽早 return/throw，主逻辑扁平化

```java
// ✅ 扁平 + 拆分
public Result process(Request req) {
    validate(req);           // 校验
    Entity e = convert(req); // 转换
    Entity s = save(e);      // 持久化
    return buildResult(s);   // 组装响应
}
// ❌ 一个方法 200 行：校验+转换+保存+日志+权限混在一起
```

### 命名
- 语义化，见名知义。反例：`check(u, p)`，正例：`validateUserCredentials(username, password)`

### 注释
- 复杂逻辑注释**为什么**（非做什么）
- 公共方法编写接口文档注释（JavaDoc / JSDoc / Docstring）
- 禁止 `i++; // i加1` 类废话注释

---

## 四、健壮性

> **适用场景**：处理外部输入、写涉及钱/状态的业务、排查偶发 NullPointerException

### 判空
- 使用语言/框架提供的工具类统一判空：
  - Java: `CollectionUtils.isEmpty(list)`、`StringUtils.isBlank(str)`
  - C#: `string.IsNullOrWhiteSpace(str)`、`list?.Any() != true`
  - Python: `if not list:`、`if not str.strip():`
  - Go: `if len(list) == 0`
- 方法返回空集合用 `Collections.emptyList()` 或 `new ArrayList<>()`，**禁止 return null**

### 入参校验
- Handler 层：使用框架校验机制（`@Valid` / `@Validated` / Pydantic / go-validator）
- Service 层：关键参数二次校验（防非 Handler 调用）

### 事务
```
声明式事务必须显式指定回滚策略（rollbackFor 或等效配置）。
注意：只有跨代理的 public 方法调用才会触发事务，同类内部调用不走代理。
```
- 读操作不加事务或用只读事务
- 事务边界越小越好，避免长事务锁表

### 异常

> **适用场景**：新写业务逻辑、排查线上报错缺少关键信息

| 类型 | 场景 |
|------|------|
| 业务异常（BusinessException） | 业务规则校验不通过 |
| 参数异常（IllegalArgumentException） | 参数非法 |
| 权限异常（ForbiddenException） | 权限/认证失败 |
| 系统异常（SystemException） | 数据库连接、外部服务不可用等 |

禁止：吞异常(`catch{}`空)、暴露内部细节（SQL 语句、堆栈放入异常消息）

### 幂等

> **适用场景**：支付、审批、扣库存、表单提交——任何"不能重复执行"的操作

- 状态机校验（操作前检查当前状态）
- 乐观锁（version 字段）
- 唯一键约束（数据库层兜底）
- 幂等键（Idempotency-Key）去重

---

## 五、性能

> **适用场景**：排查接口慢、数据量大了之后变卡、内存持续增长

| 陷阱 | 通用做法 |
|------|----------|
| N+1 查询 | 批量查询，用 Map 分组关联 |
| O(n²) 嵌套循环 | 一侧转 `Map<key, Entity>`，另一侧 `map.get(key)` O(1) |
| 循环内创建格式化对象 | 提取为 `static final` 或复用实例 |
| Stream 滥用 | 不修改外部变量；不抛受检异常；无限流用 `limit()` |
| 无差别的深度复制 | 按需复制字段，避免全量 Clone |

---

## 六、日志

> **适用场景**：排查线上问题却发现"啥也没打"、日志太多卡死磁盘、敏感信息泄露

统一日志框架（SLF4J / Log4j / Zap / logrus）。级别：

| 级别 | 用途 |
|------|------|
| `error` | 需人工介入，**必须携带异常对象** |
| `warn` | 业务降级/数据异常 |
| `info` | 关键业务节点 |
| `debug` | 调试信息 |

```java
log.info("操作成功, id={}, key={}", id, key);  // ✅ 参数化占位符
log.info("操作成功, id=" + id);                 // ❌ 字符串拼接（提前求值开销）
```
- 禁止打印大对象、密码、Token
- 异常日志：`log.error("msg", e)`，缺少异常对象不打印堆栈

---

## 七、异步

> **适用场景**：发邮件/短信/通知、批量处理耗时任务、用 `@Async` 时发现 TraceId 丢了

- 使用统一的线程池（`ThreadPoolExecutor` / `TaskExecutor`），**禁止 `new Thread()`**
- 根据任务类型使用不同线程池（IO 密集型 vs CPU 密集型）
- 异步任务独立处理异常（异步执行时调用栈已脱离）
- 注意上下文传递（RequestContext / TraceId 等需显式传递）
- 控制并发上限，防止线程池耗尽

---

## 八、SQL 安全

> **适用场景**：写动态 SQL、前端传排序字段、需要拼接表名或列名

- 参数绑定（`?` / `#{}` / `$1`）：默认使用预编译防注入
- 动态字符串替换（`${}` / 字符串拼接）：**仅限动态表名/列名**，必须经白名单校验
- 禁止 `select *`，显式列出所需字段
- 动态排序字段：必须服务端白名单校验，不通过则报参数错误

---

## 九、常量与配置

> **适用场景**：代码里出现了 `"admin"`、`1`、`"PENDING"` 这样的字符串/数字

```java
// 硬编码 → 常量类
public class Constants {
    public static final int STATUS_ACTIVE = 1;
}
// 可变配置 → 配置类（@ConfigurationProperties / @Value / config file）
@ConfigurationProperties(prefix = "app.feature")
public class FeatureConfig { ... }
```
- 禁止魔法值散落业务代码

---

## 十、设计模式原则

> **适用场景**：if-else 超过 3 个分支、同一接口有多种实现、多个流程步骤固定但细节不同

- 策略模式：≥3 个 if-else 分支考虑策略类抽取
- 工厂模式：多种实现按类型创建时使用
- 模板方法：固定流程+可变步骤
- **但**：简单 CRUD 别套模式，只有一种实现别建工厂

---

## 典型错误对照清单

Code Review 时按此清单逐项检查：

| # | 典型错误 | 正确做法 | 相关章节 |
|---|----------|----------|----------|
| 1 | Controller 里写 SQL / 调 Mapper | 业务逻辑必须下沉到 Service | [分层职责](#分层职责必须遵守) |
| 2 | Service 直接操作 `HttpServletRequest` | 需要的信息由 Controller 传入 | [分层职责](#分层职责必须遵守) |
| 3 | `return null` 给列表 | `return Collections.emptyList()` | [判空](#判空) |
| 4 | `catch (Exception e) {}` 空块 | 至少 `log.error("xxx", e)`，然后视情况抛业务异常 | [异常](#异常) |
| 5 | `log.error("失败: " + e.getMessage())` | `log.error("失败, orderId={}", orderId, e)` —— 必须传异常对象 | [日志](#六日志) |
| 6 | 循环里 `mapper.selectById(id)` | 收集 ID 列表，一次性 `selectBatchIds(ids)` | [性能](#五性能) |
| 7 | `new Thread(() -> {...}).start()` | 注入 `TaskExecutor`，`executor.execute(...)` | [异步](#七异步) |
| 8 | 动态排序 `ORDER BY ${sortField}` | 服务端白名单校验，不通过则拒绝 | [SQL 安全](#八sql-安全) |
| 9 | `if (status == 1)` 魔法值 | 定义 `ProcessStatusEnum` 或常量 | [常量与配置](#九常量与配置) |
| 10 | `@Transactional` 不加 `rollbackFor` | `@Transactional(rollbackFor = Exception.class)` | [事务](#事务) |
| 11 | 同类内 `this.methodB()` 期待事务 | 抽到独立 Service 或注入 `self` 代理 | [事务](#事务) |
| 12 | 返回集合时判空用 `list == null` | 用 `CollectionUtils.isEmpty(list)` | [判空](#判空) |
| 13 | 异步方法里用 `RequestContextHolder` | 显式传入 requestContext，在异步方法内 set | [异步](#七异步) |
| 14 | 接口返回直接把 Entity 序列化 | 定义 VO/DTO，拷贝需要的字段返回 | [分层职责](#分层职责必须遵守) |

---

## 常见问题速查（FAQ）

**Q1: 我的 Service 方法越来越长（300+ 行），怎么拆？**

先确认方法做了几件事：校验 → 查库 → 计算 → 写库 → 发通知？每一步提取为私有方法（如 `validateOrder()`、`fetchRelated()`、`calculateAmount()`、`persistResult()`），主方法只保留调用顺序。如果某些步骤可能复用，提取到独立的 Service。

**Q2: `@Transactional` 怎么不生效？**

三个常见原因：
1. **同类调用**：`this.doSomething()` 不经过 Spring AOP 代理 → 注入自身（`@Autowired private XxxService self`），通过 `self.doSomething()` 调用
2. **异常类型不对**：`rollbackFor` 没配，默认只回滚 RuntimeException → 加 `rollbackFor = Exception.class`
3. **方法不是 public**：AOP 只能代理 public 方法

**Q3: 循环里逐条查库，现在数据多了很慢，怎么优化？**

收集所有 ID → 批量查询 → 转 Map → 循环里 `map.get(id)`。这是一劳永逸的模式：

```java
import java.util.List;
import java.util.Map;
import java.util.function.Function;
import static java.util.stream.Collectors.toList;
import static java.util.stream.Collectors.toMap;

// ❌ N+1
for (Order o : orders) { User u = userMapper.selectById(o.getUserId()); }

// ✅ 批量 + Map
List<Long> userIds = orders.stream().map(Order::getUserId).distinct().collect(toList());
Map<Long, User> userMap = userMapper.selectBatchIds(userIds)
    .stream().collect(toMap(User::getId, Function.identity()));
for (Order o : orders) { User u = userMap.get(o.getUserId()); }
```

**Q4: 异步方法里 `RequestContextHolder` 拿不到当前用户了？**

线程池的线程和请求线程不同，ThreadLocal 不会传递。解决：在主线程取出 context，作为参数传入异步方法，异步方法第一行手动 set。

**Q5: 前端传排序字段，怎么防 SQL 注入？**

服务端维护一个合法排序字段的白名单 Set：
```java
private static final Set<String> ALLOWED_SORT_FIELDS = Set.of("id", "name", "createTime");
if (!ALLOWED_SORT_FIELDS.contains(sortField)) {
    throw new IllegalArgumentException("不支持的排序字段: " + sortField);
}
```

**Q6: 什么时候该用策略模式，什么时候不需要？**

≥3 个 if-else 分支 + 每个分支有独立业务逻辑 → 策略模式。只有 2 个分支或只是简单赋值 → 不需要，if-else 更清晰。

**Q7: 日志打太多/太少怎么办？**

经验法则：
- **接口入口/出口各一条 info**（含核心参数和结果）
- **调用外部服务/写库前后各一条 info**
- **catch 块里一条 error**（必须带异常对象）
- **debug 级别可随意**，线上不开 debug 级别即可

---

## 实战案例：订单状态流转

下面是一个完整的从需求到代码的实现过程，展示以上规范如何落地。

### 需求

电商订单从"待支付"→"已支付"→"已发货"→"已完成"，状态流转必须满足：
1. 只能按顺序流转，不能跳过
2. 已取消的订单不能操作
3. 支付成功后发通知（异步）
4. 接口幂等（重复请求不重复处理）

### 第一步：定义实体和枚举

以下示例基于 Java 17 + Spring Boot + MyBatis-Plus + Lombok，各代码片段按类名分别放在各自源文件中；Spring Boot 3 请将 `javax.validation` 换成 `jakarta.validation`。

```java
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;
import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.Collections;
import java.util.Set;

// 枚举替代魔法值
public enum OrderStatus {
    PENDING_PAY(0, "待支付"),
    PAID(1, "已支付"),
    SHIPPED(2, "已发货"),
    COMPLETED(3, "已完成"),
    CANCELLED(4, "已取消");

    private final int code;
    private final String desc;
    private Set<OrderStatus> next = Collections.emptySet();  // 终态默认无后续状态

    OrderStatus(int code, String desc) {
        this.code = code;
        this.desc = desc;
    }

    // 合法流转路径：字段必须先于静态块声明，否则 Java 报 illegal forward reference
    static {
        PENDING_PAY.next = Set.of(PAID, CANCELLED);
        PAID.next = Set.of(SHIPPED);
        SHIPPED.next = Set.of(COMPLETED);
    }

    public boolean canTransitTo(OrderStatus target) {
        return target != null && next.contains(target);
    }

    public int getCode() { return code; }
    public String getDesc() { return desc; }

    public static OrderStatus fromCode(Integer code) {
        if (code != null) {
            for (OrderStatus status : values()) {
                if (status.code == code) {
                    return status;
                }
            }
        }
        throw new IllegalArgumentException("未知订单状态: " + code);
    }
}

// Entity（只在 Service/Repository 层使用）
@Data
@TableName("orders")
public class Order {
    private Long id;
    private Long userId;
    private Integer status;   // OrderStatus.code
    private BigDecimal amount;
    private Integer version;  // 乐观锁
    private LocalDateTime createTime;
}
```

### 第二步：Controller — 只管参数校验和响应

```java
import lombok.Data;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;
import javax.validation.Valid;
import javax.validation.constraints.NotNull;

@RestController
@RequestMapping("/api/v1/orders")
public class OrderController {

    @Autowired
    private OrderService orderService;

    // 非 CRUD 状态流转动作：HTTP 200 + 统一响应体（URL/状态码细则见 design-api 技能）
    @PostMapping("/{id}/transit")
    public ApiResponse<Void> updateStatus(
            @PathVariable Long id,
            @RequestBody @Valid UpdateStatusReq req) {
        orderService.transitStatus(id, req.getTargetStatus());
        return ApiResponse.success("状态变更成功", null);
    }
}

// 请求 DTO（与 Entity 隔离）
@Data
public class UpdateStatusReq {
    @NotNull
    private Integer targetStatus;
}

// Service 接口（面向抽象编程）
public interface OrderService {
    void transitStatus(Long orderId, Integer targetStatusCode);
}

// 项目公共类示意（按项目约定实现；响应体字段与 design-api 的统一响应体一致）
public class ApiResponse<T> {
    private int code;          // 0 表示成功，非 0 为业务错误码
    private String message;
    private T data;

    public static <T> ApiResponse<T> success(String message, T data) {
        ApiResponse<T> resp = new ApiResponse<>();
        resp.code = 0;
        resp.message = message;
        resp.data = data;
        return resp;
    }
    // getter/setter 省略
}

public class BusinessException extends RuntimeException {
    public BusinessException(String message) { super(message); }
}
```

### 第三步：Service — 纯业务逻辑，零 Web 依赖

```java
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.core.task.TaskExecutor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

@Service
@Slf4j
public class OrderServiceImpl implements OrderService {

    @Autowired private OrderMapper orderMapper;
    @Autowired private TaskExecutor taskExecutor;  // 线程池，不 new Thread

    @Override
    @Transactional(rollbackFor = Exception.class)  // ← 必须 rollbackFor
    public void transitStatus(Long orderId, Integer targetStatusCode) {
        // 1. 业务校验（单对象判 null；集合才用 CollectionUtils.isEmpty）
        Order order = getOrderOrThrow(orderId);
        OrderStatus current = OrderStatus.fromCode(order.getStatus());
        OrderStatus target = OrderStatus.fromCode(targetStatusCode);

        if (!current.canTransitTo(target)) {
            throw new BusinessException(
                String.format("不允许从 %s 变更为 %s", current.getDesc(), target.getDesc()));
        }

        // 2. 乐观锁更新（幂等 + 并发安全）
        int rows = orderMapper.updateStatusCas(
                orderId, current.getCode(), target.getCode(), order.getVersion());
        if (rows == 0) {
            throw new BusinessException("状态已变更，请刷新后重试");
        }

        // 3. 异步通知：事务提交后再发送，避免回滚后仍发出通知
        //    Spring 5.3+/6.x 的 TransactionSynchronization 提供默认方法，仅需覆写 afterCommit
        if (target == OrderStatus.PAID) {
            TransactionSynchronizationManager.registerSynchronization(
                    new TransactionSynchronization() {
                        @Override
                        public void afterCommit() {
                            taskExecutor.execute(() -> {
                                try {
                                    notifyPaymentSuccess(orderId);
                                } catch (Exception e) {
                                    log.error("支付通知失败, orderId={}", orderId, e);  // ← 带异常对象
                                }
                            });
                        }
                    });
        }

        log.info("订单状态变更成功, orderId={}, {} → {}", orderId, current.getDesc(), target.getDesc());
    }

    private Order getOrderOrThrow(Long orderId) {
        Order order = orderMapper.selectById(orderId);
        if (order == null) {
            throw new BusinessException("订单不存在");
        }
        return order;
    }

    // 私有方法封装，保持主方法整洁
    private void notifyPaymentSuccess(Long orderId) {
        // 发短信/消息队列等
    }
}
```

> 全局异常处理器将 `BusinessException`（非法状态流转、并发冲突）映射为 HTTP 409，将 `IllegalArgumentException`（未知状态码）映射为 400，见 design-api 技能的异常映射表。

### 第四步：Repository — 纯数据操作

```java
import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;
import java.util.List;

@Mapper
public interface OrderMapper extends BaseMapper<Order> {

    // CAS 更新，version 做乐观锁
    @Update("UPDATE orders SET status = #{targetStatus}, version = version + 1 " +
            "WHERE id = #{id} AND status = #{currentStatus} AND version = #{version}")
    int updateStatusCas(@Param("id") Long id,
                        @Param("currentStatus") Integer currentStatus,
                        @Param("targetStatus") Integer targetStatus,
                        @Param("version") Integer version);

    // 批量查询（注解 SQL，避免依赖外部 XML）
    @Select("<script>SELECT * FROM orders WHERE user_id IN " +
            "<foreach collection='userIds' item='id' open='(' separator=',' close=')'>#{id}</foreach>" +
            "</script>")
    List<Order> selectByUserIds(@Param("userIds") List<Long> userIds);
}
```

### 回头看：这个案例用到了哪些规范

| 规范 | 体现位置 |
|------|----------|
| 分层职责 | Controller 只管参数 → Service 管业务 → Mapper 管数据 |
| 枚举代替魔法值 | `OrderStatus` 枚举 + `canTransitTo()` 状态机 |
| 异常分类 | `BusinessException` 区分业务 vs 系统异常，由全局处理器映射为 409 |
| 幂等 | CAS 更新 + 状态机校验，重复请求返回友好提示 |
| 事务配置 | `@Transactional(rollbackFor = Exception.class)` |
| 异步 | 注入 `TaskExecutor`，事务提交后执行，独立 try-catch |
| 日志规范 | 关键节点 info，异常带对象，参数化占位 |
| 判空统一 | 单对象判 `null`，集合用 `CollectionUtils.isEmpty()` |
| Entity/DTO 隔离 | 请求用 `UpdateStatusReq`，存储用 `Order` |

---

## 进阶技巧

### 1. 防御性编程：永远假设外部数据不可信

```java
// ❌ 假设 response 一定有数据
UserDto user = thirdPartyClient.getUser(id);
String name = user.getName();  // user 为 null → NPE

// ✅ 防御
UserDto user = thirdPartyClient.getUser(id);
if (user == null) {
    throw new SystemException("第三方用户查询为空, userId=" + id);
}
String name = ObjectUtil.defaultIfNull(user.getName(), "未知");
```

### 2. 状态机模式替代 if-else 链

当状态流转超过 5 种状态、10 条规则时，考虑引入状态机（如 Spring Statemachine 或自建 transition map），将状态规则与业务逻辑解耦。

### 3. 批量操作按页切片

```java
// ❌ 一次更新 10w 条，长事务锁表
mapper.batchUpdate(allRecords);

// ✅ 按 500 条一批，分批提交
List<Record> batch;
while (!(batch = takeNextBatch(records, 500)).isEmpty()) {
    mapper.batchUpdate(batch);
}
```

### 4. 缓存穿透/击穿/雪崩三件套

- **穿透**（查不存在的 key）→ 布隆过滤器 或 缓存空值（短 TTL）
- **击穿**（热点 key 过期）→ 互斥锁 / 永不过期 + 异步刷新
- **雪崩**（大量 key 同时过期）→ TTL 加随机值

---

## 严禁清单

- 方法过长（单方法一个屏幕无法完整阅读）| 嵌套循环 ≥4 层 | 硬编码魔法值
- `catch (Exception e) {}` 吞异常 | `return null`（集合类）
- Handler/Controller 写业务逻辑 | `new Thread()` | 日志字符串拼接
- `select *` | 循环内逐条查库 | 动态 SQL（表名/列名/排序字段）不经白名单校验

---