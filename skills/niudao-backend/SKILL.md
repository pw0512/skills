---
name: niudao-backend
description: 牛刀（JUSTEP / Newdao）低代码平台 Java 后端编码规范与高频 API 速查。仅在牛刀/JUSTEP 项目的 Spring Boot 后端写代码、改代码或排错时使用，涉及 gen-java 生成物边界、mappermanual 自定义 Mapper、MyBatis-Plus 红线、ContextUtil 登录上下文、ServiceUtil 服务互调、StorageClient/MinIO 文件存储、环境变量、事务、响应流长任务、手写 Controller 的 CommonResponse 返回值口径，或需查官方文档快照时使用。
---

# 牛刀低代码平台 · 后端编码规范

## 何时使用与快速开始

**适用范围：仅适用于牛刀 / JUSTEP（Newdao）低代码平台的 Java 后端项目**（Spring Boot + MyBatis-Plus）。平台专属约定（`/main` 开头的 URL 前缀、手写 Controller 必须返回 `CommonResponse<Object>`、禁用 `updateByPrimaryKey`、用 `ContextUtil.getEnv()` 读配置等）**不得套用到普通 Java 项目**；通用 Java/OOP 规范见 `java-quality` skill（仅作参考，无硬依赖）。

按需加载：本文件是**必须遵守的硬约定速查**；先读本文件，再按任务只打开下方参考资料表中对应的 1 个文件（路径相对本 skill 根目录），需要核对原文方法签名时再 grep `references/docs_raw/` 的页面快照。

## 一、代码边界

1. 建表必须走**平台建表** → `gen-java` 自动生成 `entity` + `mapper`，写代码直接注入使用，**不手写 entity**。
2. `src/main/gen-java/` 不可修改（编译即还原）；手写代码只放 `src/main/java/main/`。
3. 生成 mapper 的方法不够用时，才在 `mappermanual/` 新增手写 Mapper，用 **XML 承载复杂 SQL**。
4. 数据访问优先级：**MyBatis（生成 mapper + LambdaQueryWrapper）→ Java SDK（DbrestUtil）→ dbrest HTTP 接口**。

## 二、Controller 返回值口径

| 场景 | 返回值 |
|---|---|
| 平台生成的 Controller | **不限制**，保持原样不动 |
| **自己手写的 Controller** | **必须 `CommonResponse<Object>`** |

- `Object` 可以是 `Void`、字符串、数字、对象、数组等任意形式；无返回内容时用 `CommonResponse<Void>`。
- 禁止用 `ResponseEntity`、裸 `List`、裸 `Object` 直接作为手写 Controller 的返回类型；流式下载（直接写响应流、返回 `void`）是既定例外，见 `references/file-storage.md`。

```java
@RestController(value = "main-xxxController")
public class XxxController {

    @PostMapping("/main/xxx/list")
    public CommonResponse<Object> list(@RequestBody XxxRequest req) {
        return CommonResponse.success(xxxService.list(req));
    }

    @PostMapping("/main/xxx/delete")
    public CommonResponse<Void> delete(@RequestBody XxxRequest req) {
        xxxService.delete(req);
        return CommonResponse.success();
    }
}
```

## 三、MyBatis-Plus 红线

1. **禁用 `updateByPrimaryKey`** —— 平台生成的该方法有问题，统一改用 `updateById`。
2. **禁止硬编码字段名** —— 条件构造必须用 `LambdaQueryWrapper` / `LambdaUpdateWrapper` 的方法引用，不写字符串列名。

```java
// ✅ 正确
new LambdaQueryWrapper<Xxx>()
        .eq(Xxx::getProjectId, projectId)
        .like(StringUtils.hasText(name), Xxx::getName, name);

// ❌ 禁止
new QueryWrapper<Xxx>().eq("project_id", projectId).like("name", name);
```

3. 复杂 SQL（多表关联、子查询、批量特殊逻辑）放 `mappermanual` 的 XML，不在 Java 里拼 SQL 字符串。

## 四、高频 API

| 场景 | 写法 |
|---|---|
| 登录上下文 | `ContextUtil.getRequestContext(SpringWebUtil.getRequest())` → `getUserInfo()` / `getMainPersonMember()` / `getAllPersonMembers()` / `getRoles()` / `hasRole()` |
| 请求 / 响应 | `SpringWebUtil.getRequest()` / `getResponse()`；自定义 Controller 必须把 request 往下传 |
| 服务名 | `ContextUtil.getServiceName()` |
| 服务互调 | `ServiceUtil.get/post/put/delete(request, serviceName, path, ...)`，传当前 request 以透传登录态 |
| 对外 URL | `RequestUtil.buildRequestUrl(request, serviceName, path)`；`ServiceUtil.getServiceUrl()` 返回**内网地址**，不可给浏览器 |
| 环境变量 | `ContextUtil.getEnv(...)`，禁用 `System.getenv()` |
| 事务 | `@Transactional(rollbackFor = Exception.class)`；跨服务 `@GlobalTransactional` |
| 异常 | 继承 `BaseRuntimeException` |
| 文件存储 | `StorageClient.getInstance()` → `StorageApi`（上传 / 下载 / 删除 / 打包） |
| 原生 MinIO | `MinioClientFactory.getMinioClient(request)`（bucket 级、批量删除） |
| 异步 | 注入 `ThreadPoolConfig` 的 `shortLivedThreadPool` / `generalThreadPool`，禁 `new Thread` |
| 长任务 | 服务勾选「响应流模式」+ `ProgressiveTaskUtil.getCurrentTask().setPercent(i, "进度", ext)`（后两个参数不可为 null），响应 `text/event-stream` |
| 工具 | Hutool `BeanUtil` / `ObjectUtil` / `JSONUtil`；日志 `@Slf4j` |

## 五、禁止清单

1. ❌ 改 `gen-java/`、手写 entity、建表不走平台
2. ❌ 跳过生成 mapper 直接写自定义 mapper
3. ❌ 手写 Controller 返回 `ResponseEntity` / 裸类型（必须 `CommonResponse<Object>`；流式下载除外）
4. ❌ 用 `updateByPrimaryKey`（改用 `updateById`）
5. ❌ 在 MyBatis-Plus 里硬编码字段名
6. ❌ 把 `ServiceUtil.getServiceUrl()` 结果返给浏览器
7. ❌ 用 `System.getenv()` 读配置
8. ❌ 手写 Maven 依赖写进 `auto generated start/end` 注释块
9. ❌ 自定义 Controller 漏传 `SpringWebUtil.getRequest()`（丢登录态）
10. ❌ 多实例部署把文件写应用内部目录

## 六、约定俗成

- URL 以 `/main` 开头（优先于 REST 命名习惯），如 `/main/file/upload`。
- Controller 命名：`@RestController(value = "main-xxxController")`，参考 `gen-java/main/controller` 生成类。
- 分页用 `PageUtil`；多数据库用 `databaseId`；Redis / 外部库连接参数从平台配置读取。

## 七、参考资料

| 文件 | 内容 |
|---|---|
| `references/guide-full.md` | 完整编码指导：10 章，含示例代码、官方链接索引、数据访问 / 文件存储 / 环境变量 / 异常处理细则 |
| `references/data-access.md` | 数据访问与 MyBatis-Plus 规范详解：生成 mapper 用法、自定义 Mapper + XML、事务、分页 |
| `references/file-storage.md` | 文件存储：StorageApi 上传下载删除打包、原生 MinIO 客户端、临时文件 |
| `references/docs_raw/` | 官方文档 67 个页面的正文快照（按文件名 grep 查原文方法签名，文件名即主题索引），校验信息见 `references/docs_raw/_index.json`；敏感 Cookie / Token / 内网地址已脱敏为 `<...>` 占位符 |

官方文档入口：<官方文档域名>/default.html
