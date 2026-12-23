# 牛刀平台低代码项目 · 后端编码指导

> 来源：官方文档 <官方文档域名>/default.html（开发手册 / 用户手册）的后端相关页面整理，共 67 个页面快照，整理日期 2026-12-07。
> 原始页面正文留存于同级 `docs_raw/` 目录（按页面语义命名，索引见 `docs_raw/_index.json`），需要查原文方法签名时可直接检索。
> 本文件仅适用于牛刀 / JUSTEP 平台项目；如与具体项目的既有约定冲突（如接口返回包装类），以该项目自身规范为准。
> **本 skill 强制红线（优先于官方文档示例）**：手写 Controller 必须返回 `CommonResponse<Object>`；禁用 `updateByPrimaryKey`（改用 `updateById`）；MyBatis-Plus 禁止硬编码字段名。详见 `data-access.md`。
> 平台在官方文档中自称 Newdao / Justep Cloud，核心包名统一为 `com.justep.*`、业务包前缀统一为 `main`。

---

## 1. 平台定位与工程结构

### 1.1 这是低代码平台，代码分两层

| 层级 | 路径 | 谁维护 | 规则 |
|---|---|---|---|
| 自动生成 | `src/main/gen-java/main/` | 平台 | **不可修改**，每次服务编译都会覆盖还原 |
| 手写代码 | `src/main/java/main/` | 开发者 | 所有新开发都在这里，平台不管理这些文件 |

平台建表（数据模型 `*.data.m`）后，编译会生成：

- `gen-java/main/entity/Xxx.java` —— 实体类，全字段 + get/set，`@TableField` 映射列名
- `gen-java/main/mapper/XxxMapper.java` —— 继承 `BaseMapper<Xxx>`，自带 6 个方法：`insert` / `updateByPrimaryKey` / `deleteByPrimaryKey` / `findByPrimaryKey` / `findAll` / `countAll`。**其中 `updateByPrimaryKey` 有已知问题，禁止使用，更新一律走 `updateById`。**
- `gen-java/main/controller/` —— controller 类
- `gen-java/main/service/` —— service 接口
- `java/main/service/` —— **service 实现类**（业务逻辑写这里）

调用链：请求 → gen-java controller → gen-java service 接口 → java service 实现 → mapper。

### 1.2 技术栈与包规范

- SpringBoot 2.6.x + Maven + MyBatis / MyBatis-Plus（不使用 JPA）
- 默认 parent：`com.justep.cloud:project-boot-parent:2.0`，**建议不要替换**
- 约定包（利用 SpringBoot 默认扫描自动注册）：

| 用途 | 包 |
|---|---|
| 控制器 | `main.controller` |
| 服务 | `main.service` |
| 自定义 Mapper | `main.mapper`（本规范推荐 `main.mappermanual`，见 §2.3） |
| 实体 / VO | `main.entity` / `main.vo` |
| 配置 | `main.common.config` |

- 每个应用默认只用主模块 `main`；新增后端模块需从架构图添加「SpringBoot 服务模板」，服务名只允许字母数字且以字母开头。
- 云 IDE 下**只有 main 模块支持热加载**，其它模块改完要「重启制作台」。

### 1.3 代码落位（强约束）

1. 数据库建表**走平台创建**，平台在 `gen-java` 下生成 entity 和 mapper，写代码时**直接注入使用**，不手写 entity、不改生成物。
2. **只有生成 mapper 的方法确实不满足需求时**，才在 `src/main/java/main/mappermanual/` 下新增手写 Mapper，用 **XML 承载复杂 SQL**（可参考项目已有的 `mappermanual` 示例）。
3. 所有改动集中在 `src/main/java/main/`；后端项目默认只做后端，界面调整以接口文档交付前端。

---

## 2. 数据访问

### 2.1 优先级（官方明确给出）

> 后端访问数据：**优先 MyBatis → 其次 Java SDK → 最后数据访问接口（DBRest HTTP）**

| 方式 | 适用场景 | 入口 |
|---|---|---|
| MyBatis / MyBatis-Plus | 常规 CRUD、复杂 SQL | 生成的 mapper + `LambdaQueryWrapper` / `LambdaUpdateWrapper`（按 §2.2 红线，不用字符串列名） |
| Java SDK（数据引擎） | 跨数据集、跨应用、需要关联/子查询 | `DbrestWrapper` + `DbrestUtil` + `DbrestResult` |
| 数据访问接口 | 前后端通用 HTTP 调用 | `GET/POST/PUT/DELETE /{微服务}/{模块}/dbrest/{数据集}` |

### 2.2 直接使用自动生成的 mapper

```java
@Autowired
private OrdermMapper ordermMapper;

// 查询（用方法引用，不写字符串列名）
List<Orderm> list = ordermMapper.selectList(
        new LambdaQueryWrapper<Orderm>()
                .like(Orderm::getOrderNo, "001")
                .eq(Orderm::getValid, 1));

// 新增
ordermMapper.insert(orderm);

// 修改：按主键用 updateById（不要用 updateByPrimaryKey）
ordermMapper.updateById(orderm);

// 修改：按条件用 LambdaUpdateWrapper
ordermMapper.update(null, new LambdaUpdateWrapper<Orderm>()
        .eq(Orderm::getOrderNo, "xxx")
        .set(Orderm::getMoney, 100));

// 删除
ordermMapper.delete(new LambdaQueryWrapper<Orderm>().like(Orderm::getOrderNo, "001"));
```

> 官方文档原文使用的是 `QueryWrapper` + 字符串列名（`qw.like("orderNo", ...)`）与 `updateByPrimaryKey`，**这两点在本规范都禁止**，请按上面的写法执行。

在「服务」界面用**数据方法维护**可给数据集追加查询/修改/删除方法，方法实现会写入 `gen-java` 下对应 Mapper；勾选「结果分页」返回 MyBatis-Plus 的 `Page`。

分页转换用平台工具类：

```java
com.justep.cloud.data.PageRequest req = new PageRequest(page, size);
com.baomidou.mybatisplus.extension.plugins.pagination.Page<Orderm> mp =
        ordermMapper.queryPagedEntityByFidIsNotNull(PageUtil.toMybatisPageRequest(req));
return PageUtil.fromMybatisPage(mp);   // 返回 com.justep.cloud.data.Page
```

### 2.3 自定义 mapper（推荐 mappermanual + XML）

```java
@Mapper
public interface OrderdCustomMapper extends BaseMapper<main.entity.Orderd> {
    int queryOrderReport(@Param("siteCode") String siteCode);
}
```

- 复杂 SQL 放到 XML，不要堆注解 SQL；同 id 可用 `databaseId` 区分数据库：

```xml
<select id="queryOrder" resultType="Map">
    select o.fid, o.orderNo, concat(fid, orderNo) as newid from main_orderm o
</select>
<select id="queryOrder" resultType="Map" databaseId="SQLSERVER">
    select o.fid, o.orderNo, fid + orderNo as newid from main_orderm o
</select>
```

支持的 databaseId：达梦、DB2、金仓、MySQL、Oracle、PostgreSQL、SQL Server、TDengine。也可用 `<when test="_databaseId=='SQLSERVER'">` 在同一 SQL 内分支。

- 批量多语句：`<foreach ... separator=";">` + 架构里把数据库连接属性设为 `allowMultiQueries=true`（开发架构、运行架构都要设；「高级-数据库设置」里的配置**不带入发布后环境**）。
- 动态表名必须做正则 + 白名单校验（如项目中的 `TableNameValidator`），防 SQL 注入。

### 2.4 数据引擎 Java SDK（备选）

- `com.justep.tools.mybatis.DbrestWrapper(String serviceName, String moduleName, String dataModelName)`：QueryWrapper 风格，扩展 `leftJoin/innerJoin/on`、`addSubQueryWrapper`；**不支持 lambda 实体写法**（`qw.lambda().eq(User::getName,...)` 不可用）。
- `DbrestUtil.selectAll / selectPage / get / getStream / upsert / delete / deleteByCondition`。
- 注意 `DbrestUtil.get(wrapper, null)` 默认只返回 100 条，取全部要 `new PageRequest(1, -1)` 或改用 `selectAll()`。
- SQL 数据集参数名带 `$`，如 `wrapper.eq("$score", 90)`。
- 数据集扩展方法用 Spring Event：`@EventListener(condition="#event.dataModelName=='buy' && #event.method=='copy'")`，处理完必须 `event.setHandled(true)` + `event.setResult(json)`。

### 2.5 事务

| 类型 | 适用 | 做法 |
|---|---|---|
| 应用内事务 | 资源都在本应用 | 服务请求定义勾选「启用事务」，编译后在 controller 方法加 `@Transactional`；手写代码直接用 `@Transactional(rollbackFor = Exception.class)` |
| 分布式事务 | 跨应用 API 调用 | 勾选「启用分布式事务」→ `@GlobalTransactional`；自定义 Controller 上手工加 `com.justep.tools.db.GlobalTransactional` |

底层由 DBProxy 数据库代理服务转发所有 SQL，同时提供分布式事务与数据权限。

---

## 3. 上下文：当前登录者、请求、响应

### 3.1 标准三步（最常用）

```java
HttpServletRequest request = SpringWebUtil.getRequest();          // com.justep.util.SpringWebUtil
RequestContext rc = ContextUtil.getRequestContext(request);      // com.justep.util.ContextUtil

UserInfo      user  = rc.getUserInfo();
List<PersonMember> all  = rc.getAllPersonMembers();
PersonMember  main = rc.getMainPersonMember();
PersonMember  curr = rc.getCurrentPersonMember(request);
List<Role>    roles = rc.getRoles();
boolean       isAdmin = rc.hasRole("admin");
```

`PersonMember` 可取组织节点：`getDpt()` / `getOgn()` / `getPos()`，节点上有 `getName()/getId()/getCode()/getFid()/getFname()/getFcode()`。

> 坑：通过 `AuthUtil.tokenLogin` 登录后**不能**直接用上述 API 取上下文，需改调 `/uaa/userinfo` 与 `/uaa/dbrest/orgs`。

### 3.2 请求 / 响应

```java
HttpServletRequest  req = SpringWebUtil.getRequest();
HttpServletResponse rep = SpringWebUtil.getResponse();   // 文件下载、自定义响应头时用
```

服务请求的 3 个系统内置参数（**当前用户ID、当前用户名、授权控制范围**）由网关自动施加，**不要从前端传入**，也不要自行设计同名参数。

### 3.3 ContextUtil 全量速查

| 方法 | 用途 |
|---|---|
| `getRequestContext(HttpServletRequest)` | 获取当前登录者上下文（见上） |
| `getServiceName()` | 获取当前服务名，如 `entry`、`wf`、自建服务 |
| `getEnv(String key)` | 获取环境变量 + Java Properties，**云端/本地 IDE 通用** |
| `getProtocol()` | 请求网络协议 |
| `isLocalIde()` | 是否本地 IDE 环境 |
| `serviceExisting(String name)` | 判断服务是否存在 |

---

## 4. 服务名与服务调用

### 4.1 获取服务名 / 服务地址

| 需求 | 方法 | 返回示例 |
|---|---|---|
| 当前服务名 | `ContextUtil.getServiceName()` | `entry` |
| 内网服务全路径 | `ServiceUtil.getServiceUrl("entry")` | `http://localhost:10010/local_ide_router/entry.nd-tenant-xxx` |
| 内网服务名 | `ServiceUtil.getServiceName("entry")` | `entry.nd-tenant-xxx` |
| 内网域名 / 主机 | `getServiceDomainName` / `getServiceHostName` | `entry.nd-tenant-xxx` |
| **浏览器可访问的外部地址** | `RequestUtil.buildRequestUrl(SpringWebUtil.getRequest(), serviceName, path)` | `https://xxx/oa/main/geturl` |

> **重要**：`ServiceUtil.getServiceUrl()` 拿到的是**内网地址，不能给浏览器访问**。拼给第三方/前端的 URL 一律用 `RequestUtil.buildRequestUrl(...)`；只取域名时传 `serviceName=null, path=""`。

### 4.2 平台内服务互调（推荐写法）

```java
// 必须把当前请求传进去，以透传登录上下文等请求头
JSONObject ret = ServiceUtil.post(
        SpringWebUtil.getRequest(), "wf", "/BusinessServer/business-action", params);

// 调用本服务
JSONArray arr = ServiceUtil.get(
        SpringWebUtil.getRequest(), ContextUtil.getServiceName(),
        "/main/fuwu/goodslist", null, JSONArray.class);
```

`ServiceUtil` 提供 `get/post/put/delete`，两类重载：

1. `(contextRequest, serviceName, path, body/params[, responseType])` —— 平台内调用，**推荐**
2. `(url, body/params, headers[, responseType, callback, respHeader])` —— 开放式，可调外部 API；支持 `AbstractHttpEntity` 文件上传、`ServiceRequestBuildCallback` 定制超时等

异常统一为 `ServiceConnectionException` / `ServiceResponseException`（响应码 >= 300）。

辅助方法：`getExtHeaders(request)`、`getExtHeadersWithoutLoginContext(request)`、`getUserSession(request)`。

### 4.3 其它服务相关工具

| 类 | 常用方法 |
|---|---|
| `com.justep.util.net.RequestUtil` | `buildRequestUrl` / `getKong2Url` / `getRequestOrigin` / `getServiceGatewayHostname` / `getServerPortString` |
| `com.justep.util.net.AuthUtil` | `login(uri,user,pwd)` / `tokenLogin(token)`，返回 user_session |
| `com.justep.util.TenantUtil` | `getTenantCode()` |
| `com.justep.util.URLUtil` | `encodeURIComponent` / `decodeURIComponent`（**后端 URL 编解码统一用它**，避免前后端编码规范不一致） |
| `com.justep.util.JsonUtil` | `getString/getInteger/getJSONObject(json, "$.a.b[0].c")` / `toJSONString` |
| `com.justep.util.PasswordUtil` | 密码相关 |

---

## 5. 环境变量与配置

### 5.1 定义位置与命名规则

- `service/main/deploy/dev.def.xml`（开发）、`production.def.xml`（生产）的 `<properties><property .../></properties>` 就是环境变量。
- 命名：模块内属性 → **`MAIN_` + 属性名大写**（如 `autoNotify` → `MAIN_AUTONOTIFY`）；组件内属性 → **`COMP` + 组件名大写 + `_` + 属性名大写**（如 `COMP_REDIS_REDISSERVICEADDRESS`）。也可用 `env` 属性显式指定，`env="-"` 表示不生成环境变量。
- 组件的环境变量名前缀跟随**组件 ID**，改名后前缀跟着变，可在「高级-系统环境变量」核对。

### 5.2 读取

```java
String v = ContextUtil.getEnv("MAIN_AUTONOTIFY");   // 推荐，云端 + 本地 IDE 都能用
```

> 官方说明：云端运行用 `System.getProperty()`，本地 IDE 用 `System.getenv()`；**统一用 `ContextUtil.getEnv()` 抹平差异**。

常用内置变量：

| 用途 | 变量 |
|---|---|
| Redis 地址 / 授权 | `COMP_REDIS_REDISSERVICEADDRESS` / `COMP_REDIS_REDISAUTH` |
| 外部数据库连接 | `COMP_DATABASE2_DBHOST/DBPORT/DBNAME/DBUSER/DBPASSWD/DBTYPE/DBSCHEMA/DBPROPERTIES` |
| 网关 / 域名 | `BASE_DOMAIN` 等（可用 `ContextUtil.getEnv("BASE_DOMAIN")` 取） |

`Redis` 生产环境必须用客户自建实例，在「应用服务管理 → 配置 → 中间件配置」中修改；连接参数走环境变量，不要硬编码。

配置文件界面由模块目录下的 `configurable.schema.json`（XRender 模板）定义。

### 5.3 依赖管理

- 公共依赖：在 `pom.xml` 的 `<!-- auto generated start -->` / `<!-- auto generated end -->` **注释块之外**添加，块内会被编译覆盖；或在 IDE「设置依赖」里填 groupId/artifactId/version，编译后写入 pom。
- 私有 jar：放到 `service/main/lib/`，执行「服务编译」，系统扫描后生成 pom 依赖并安装到本地仓库（官方文档示例即为 `minio-2.0.4.jar`）。
- 与平台自带 jar 版本冲突时，在 `project.xml` 的 `dataframe` 同级加 `<overridePackages>包路径</overridePackages>`（多个逗号分隔，最左匹配）。
- 定制 Spring Bean：在 `project.xml` 声明 `<overrideBean>bean名</overrideBean>`，再在 `main.common.config` 写同名 Bean，注入系统配置类（如 `MainDatabaseConfig`）后调用其生成方法改配置。

---

## 6. MinIO / 文件存储

### 6.1 架构认知

平台提供 **storage 存储服务**（应用自带，默认不显示在架构图；可在 `/mode/service/service-acl.json` 把 `storage.disabled` 设为 `false` 显示），后端通过它与 **MinIO 对象存储**交互。MinIO 兼容 S3 API，用于图片、视频、附件等非结构化数据。**不要自己拼 MinIO 连接参数**。

### 6.2 常规附件：StorageApi（首选）

```java
StorageApi storageApi = StorageClient.getInstance();       // com.justep.clients.StorageClient
// StorageClient.getInstance(RequestType.APPLICTION_JSON)  // 打包下载时用
// StorageClient.getInstance(ServiceUtil.getServiceUrl(ContextUtil.getServiceName())) // 指定服务
```

| 操作 | 方法 | 请求类型 |
|---|---|---|
| 上传 | `postObject(InputStream userfile, String storeFileName[, ...])` | `NORMAL` 或空 |
| 下载/预览 | `getFileAsFeignResponse(storeFileName, realFileName)` → `Response` | `NORMAL` |
| 删除 | `removeObject(storeFileName)` | `NORMAL` |
| 打包下载 | `getBatchZipStreamAsFeignResponse(JSONArray files, zipFileName)` | **`APPLICTION_JSON`** |

- `storeFileName` 推荐格式：`/{yyyy}/{MM}/{dd}/anoy_{文件名}`，用 UUID + 扩展名防重名。
- 服务模型的请求参数**不支持文件**，所以文件上传必须**自定义 Controller**：

```java
@RestController(value = "main-fileCustomController")
public class FileCustomController {
    @RequestMapping(value = "/main/file/upload", method = RequestMethod.POST)
    public CommonResponse<Object> upload(@RequestParam("pid") String pid,
                                         @RequestParam("files") List<MultipartFile> files) throws Exception {
        SecurityUtil.encodeAndCheck(pid);
        return CommonResponse.success(fileService.uploadFile(files));
    }
}
```

> 手写 Controller 的返回口径是 `CommonResponse<Object>`；官方的 `ResponseEntity<String>` 写法不再使用。

- 下载时把 `Response.body().asInputStream()` 写入 `SpringWebUtil.getResponse().getOutputStream()`，按需设置 `Content-Type`、`Content-Disposition`（文件名用 `URLEncoder.encode(..., "UTF-8")`）。
- 前端调用地址统一走 `this.getServiceUrl("/main/...")`。

### 6.3 原生 MinIO 客户端（需要 bucket / 批量删除等）

```java
import storage.util.MinioClientFactory;
import io.minio.MinioClient;

@Autowired MinioClientFactory minioClientFactory;

HttpServletRequest request = SpringWebUtil.getRequest();
MinioClient minioClient = minioClientFactory.getMinioClient(request);
// bucketExists / makeBucket / listObjects / putObject / getObject / statObject / removeObject / removeBucket
```

适用于按日期建 bucket、批量清理临时文件这类 StorageApi 不覆盖的操作。管理入口：企业门户 → 资源 → 对象存储管理。

### 6.4 临时文件

多实例部署**不能把文件写在应用内部目录**。两种方案：共享存储 `/storage/data`（文件多时有性能问题）或对象存储（MinIO）。按日期建目录/bucket，上传前清理昨天的。

---

## 7. 异常处理

```java
import com.justep.lang.exception.BaseException;
import com.justep.lang.exception.BaseRuntimeException;
import org.springframework.http.HttpStatus;

throw new BaseRuntimeException(HttpStatus.NOT_FOUND.value(), "配置未定义");
throw new BaseRuntimeException("001", HttpStatus.UNAUTHORIZED.value(),
        "当前账户名已经被锁定，请稍后重试", null);
```

- 用基类抛异常会**去掉 stack**，前端不会打印堆栈。
- 参数：`message`（必填，用户可见）、`code`（业务错误码）、`status`（默认 500，推荐显式指定）、`detail`（暴露到前端，禁止敏感信息）、`type` 自动取全类名。
- code 推荐格式：`{serviceName}-{moduleName}-{apiName}-{errorCode}`，例 `entry-uaa-login-001`。
- Spring 框架自身异常用 `@RestControllerAdvice` 统一兜底（可统一捕获 SQL 连接异常返回中文提示，如 `CusExceptionHandler`）。

---

## 8. 接口与编码规范（本规范落地口径）

| 项 | 约定 |
|---|---|
| URL | **必须以 `/main` 开头**（项目规则，优先级高于 REST 命名习惯），如 `/main/file/upload`、`/main/report/xxx` |
| 返回值 | 平台生成的 Controller 不限制；**自己手写的 Controller 必须 `CommonResponse<Object>`**（`Object` 可为 Void / 字符串 / 数字 / 对象 / 数组） |
| Controller | `@RestController(value = "main-xxxController")`，参考 `gen-java/main/controller` 下生成的类 |
| 事务 | `@Transactional(rollbackFor = Exception.class)` |
| 日志 | Lombok `@Slf4j` |
| 条件构造 | `LambdaQueryWrapper<T>` + 私有 `addConditionIfPresent()` |
| 对象拷贝 / 判空 / JSON | Hutool `BeanUtil.copyProperties` / `ObjectUtil.isEmpty` / `JSONUtil` |
| 异步 | 注入 `ThreadPoolConfig` 的 `shortLivedThreadPool` / `generalThreadPool`，**禁止 `new Thread`** |
| 长任务 | 定义服务时勾选「启用响应流模式」，`ProgressiveTaskUtil.getCurrentTask().setPercent(i, "进度", extInfo)`，响应 `text/event-stream` |
| 请求返回头 | 自定义 header 用 `ServiceResponseUtils.getSystemHeader()` 等工具补齐 |

---

## 9. 禁止清单（踩坑速记）

1. ❌ 修改 `src/main/gen-java/` 下任何文件（编译即还原）。
2. ❌ 手写 entity 或自己建表不走平台（entity 必须来自平台生成）。
3. ❌ 一上来就写自定义 mapper —— 先用生成 mapper + 数据方法维护，不够再写 `mappermanual` + XML。
4. ❌ 手写 Controller 返回 `ResponseEntity` / 裸 `List` / 裸 `Object`（必须 `CommonResponse<Object>`，流式下载除外）。
5. ❌ 调用 `updateByPrimaryKey`（有已知问题，改用 `updateById`）。
6. ❌ 在 MyBatis-Plus 条件构造里硬编码字段名（必须用 `LambdaQueryWrapper` 方法引用）。
7. ❌ 把 `ServiceUtil.getServiceUrl()` 的结果返回给浏览器（那是内网地址）。
8. ❌ 用 `System.getenv()` 直接读配置（云端读不到），统一 `ContextUtil.getEnv()`。
9. ❌ 把手工 Maven 依赖写进 `auto generated start/end` 注释块。
10. ❌ 自定义 Controller 里漏传 `SpringWebUtil.getRequest()` 导致登录上下文丢失。
11. ❌ 多实例部署把文件写到应用内部目录。
12. ❌ 未经要求改动前端工程、提交或推送代码。

---

## 10. 官方文档索引（后端高频）

| 主题 | 地址 |
|---|---|
| 帮助中心入口 | <官方文档域名>/default.html |
| 服务模型·写代码 | `/dev-guide/biz-model/service-model/service-request/write-code.html` |
| 请求 / 服务 / 数据方法 | `/dev-guide/biz-model/service-model/service-request/{request,service,mapper}.html` |
| 自定义 mapper / controller | `/dev-guide/biz-model/service-model/service-request/custom-{mapper,controller}.html` |
| MyBatis 使用说明 | `/dev-guide/biz-model/data-model/backend-access-data/mybatis-use.html` |
| 代码模型（entity/mapper 生成） | `/dev-guide/biz-model/data-model/code-model/code-model.html` |
| Java SDK（数据引擎） | `/dev-guide/biz-model/data-model/backend-access-data/java-sdk.html` |
| 数据访问接口 | `/dev-guide/biz-model/data-model/data-access-func.html` |
| 后端访问数据 | `/dev-guide/biz-model/data-model/backend-access-data/backend-access-data.html` |
| ContextUtil | `/dev-guide/biz-model/service-model/appendix/context-util.html` |
| RequestContext | `/dev-guide/biz-model/service-model/appendix/request-context.html` |
| SpringWebUtil | `/dev-guide/biz-model/service-model/appendix/spring-web-util.html` |
| ServiceUtil | `/dev-guide/biz-model/service-model/appendix/service-util.html` |
| RequestUtil / AuthUtil / URLUtil / JsonUtil / TenantUtil | `/dev-guide/biz-model/service-model/appendix/*.html` |
| 后端调用服务 | `/dev-guide/biz-model/service-model/backend-call-service.html` |
| 后端获取浏览器域名 | `/dev-guide/biz-model/service-model/backend-call-service/get-domain.html` |
| 获取当前登录者组织信息 | `/dev-guide/biz-model/ogn-auth-model/user-permission-info/context-comp.html` |
| 使用环境变量 | `/dev-guide/biz-model/service-model/code-model/use-environment-variables.html` |
| 引入外部依赖 | `/dev-guide/biz-model/service-model/code-model/import-external-dependency.html` |
| 启用事务 | `/dev-guide/biz-model/service-model/code-model/enable-transactions.html` |
| 服务端代码异常处理 | `/dev-guide/biz-model/service-model/use-case/java-exception.html` |
| 使用 Redis / 获取数据库连接参数 | `/dev-guide/biz-model/service-model/use-case/{redis,get-external-database}.html` |
| spring-context 扩展机制 | `/dev-guide/biz-model/service-model/use-case/spring-context.html` |
| 文件存储 Java SDK | `/dev-guide/biz-middleware/file-storage/file-storage-api.html` |
| 文件上传/下载/删除/打包 | `/dev-guide/biz-middleware/file-storage/attachment-download-package.html` |
| 临时文件存储（原生 MinIO） | `/dev-guide/biz-middleware/file-storage/custom-save.html` |
| 存储服务（MinIO 介绍） | `/dev-guide/biz-model/framework-design/svc-explain/storage-svc.html` |
| 服务模块规范 | `/dev-guide/app-dev/app-framework/service-module/module.html` |
| 调用服务返回分页数据 | `/dev-guide/biz-model/service-model/use-case/sb-return-page-data.html` |
| 响应流模式（长任务） | `/dev-guide/biz-model/service-model/use-case/long-time-service.html` |
| MyBatis 多数据库 / 多语句 | `/dev-guide/biz-model/service-model/use-case/{mybatis-multi-database,allow-multi-queries}.html` |

> 说明：官方文档中自定义 mapper 示例目录写作 `java/main/mapper`，本规范统一使用 `java/main/mappermanual` + XML，二者定位一致。
