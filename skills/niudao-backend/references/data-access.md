# 数据访问与 MyBatis-Plus 规范

## 一、访问优先级

> 优先 MyBatis → 其次 Java SDK（数据引擎）→ 最后数据访问接口（DBRest HTTP）

| 方式 | 适用场景 | 入口 |
|---|---|---|
| MyBatis / MyBatis-Plus | 常规 CRUD、复杂 SQL | 生成的 mapper + `LambdaQueryWrapper` / `LambdaUpdateWrapper` |
| Java SDK（数据引擎） | 跨数据集、跨应用、需要关联 / 子查询 | `DbrestWrapper` + `DbrestUtil` + `DbrestResult` |
| 数据访问接口 | 前后端通用 HTTP 调用 | `GET/POST/PUT/DELETE /{微服务}/{模块}/dbrest/{数据集}` |

## 二、本规范红线（优先于官方示例）

1. **禁用 `updateByPrimaryKey`。** 平台生成的该方法存在问题，一律改用 `updateById`。
2. **禁止硬编码字段名。** 条件构造必须用方法引用，不写字符串列名。

官方文档的示例大量使用 `QueryWrapper` + 字符串列名（如 `qw.like("orderNo", "001")`），**不要照抄**，按下面的写法改写。

```java
// ✅ 推荐：Lambda 方法引用
@Autowired
private OrdermMapper ordermMapper;

List<Orderm> list = ordermMapper.selectList(
        new LambdaQueryWrapper<Orderm>()
                .eq(Orderm::getValid, 1)
                .like(StringUtils.hasText(orderNo), Orderm::getOrderNo, orderNo)
                .orderByDesc(Orderm::getCreateTime));

// ✅ 更新：updateById，不用 updateByPrimaryKey
Orderm update = new Orderm();
update.setFid(fid);
update.setMoney(new BigDecimal("100"));
ordermMapper.updateById(update);

// ✅ 按条件更新：LambdaUpdateWrapper
ordermMapper.update(null, new LambdaUpdateWrapper<Orderm>()
        .eq(Orderm::getOrderNo, orderNo)
        .set(Orderm::getMoney, new BigDecimal("100")));

// ✅ 删除
ordermMapper.delete(new LambdaQueryWrapper<Orderm>().eq(Orderm::getFid, fid));
```

- 条件方法 `eq / ne / like / in / between / isNull` 的第一个参数支持「条件开关」重载，用它替代 if 判断拼条件。
- 需要复用条件时抽一个私有方法（如 `addConditionIfPresent()`）返回 wrapper，避免重复代码。

## 三、自动生成的 mapper

- 平台建表后自动生成 `entity` + `mapper`，直接 `@Autowired` 注入即可，**不手写 entity、不改生成物**。
- 在「服务」界面用**数据方法维护**可给数据集追加查询 / 修改 / 删除方法，实现写入 `gen-java` 下对应 Mapper。
- 勾选「结果分页」时方法返回 MyBatis-Plus 的 `Page`。

分页转换统一用平台工具类：

```java
com.justep.cloud.data.PageRequest req = new PageRequest(page, size);
com.baomidou.mybatisplus.extension.plugins.pagination.Page<Orderm> mp =
        ordermMapper.queryPagedEntityByFidIsNotNull(PageUtil.toMybatisPageRequest(req));
return PageUtil.fromMybatisPage(mp);   // 返回 com.justep.cloud.data.Page
```

## 四、自定义 mapper（`mappermanual` + XML）

只有在生成 mapper 不满足需求时才写。复杂 SQL 放 XML，不堆注解 SQL。

```java
@Mapper
public interface OrderdCustomMapper extends BaseMapper<main.entity.Orderd> {
    int queryOrderReport(@Param("siteCode") String siteCode);
}
```

- 同 id 可用 `databaseId` 区分数据库：

```xml
<select id="queryOrder" resultType="Map">
    select o.fid, o.orderNo, concat(fid, orderNo) as newid from main_orderm o
</select>
<select id="queryOrder" resultType="Map" databaseId="SQLSERVER">
    select o.fid, o.orderNo, fid + orderNo as newid from main_orderm o
</select>
```

- 支持的 `databaseId`：达梦、DB2、金仓、MySQL、Oracle、PostgreSQL、SQL Server、TDengine。也可在单条 SQL 内用 `<when test="_databaseId=='SQLSERVER'">` 分支。
- 批量多语句：`<foreach ... separator=";">` + 架构里把数据库连接属性设为 `allowMultiQueries=true`（开发架构、运行架构都要设；「高级-数据库设置」的配置**不带入发布后环境**）。
- 动态表名必须做正则 + 白名单校验（如 `TableNameValidator`），防 SQL 注入。

## 五、事务

| 类型 | 适用 | 做法 |
|---|---|---|
| 应用内事务 | 资源都在本应用 | 服务请求勾选「启用事务」，或手写代码直接 `@Transactional(rollbackFor = Exception.class)` |
| 分布式事务 | 跨应用 API 调用 | 勾选「启用分布式事务」→ `@GlobalTransactional`；自定义 Controller 上手工加 `com.justep.tools.db.GlobalTransactional` |

底层由 DBProxy 数据库代理服务转发所有 SQL，同时提供分布式事务与数据权限。

## 六、数据引擎 Java SDK（备选）

- `com.justep.tools.mybatis.DbrestWrapper(String serviceName, String moduleName, String dataModelName)`：QueryWrapper 风格，扩展 `leftJoin / innerJoin / on`、`addSubQueryWrapper`；**不支持 lambda 实体写法**。
- `DbrestUtil.selectAll / selectPage / get / getStream / upsert / delete / deleteByCondition`。
- `DbrestUtil.get(wrapper, null)` 默认只返回 100 条，取全部用 `new PageRequest(1, -1)` 或改用 `selectAll()`。
- SQL 数据集参数名带 `$`，如 `wrapper.eq("$score", 90)`。
- 数据集扩展方法用 Spring Event：`@EventListener(condition="#event.dataModelName=='buy' && #event.method=='copy'")`，处理完必须 `event.setHandled(true)` + `event.setResult(json)`。
