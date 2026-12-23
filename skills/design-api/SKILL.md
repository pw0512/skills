---
name: design-api
description: 跨语言 REST API 设计规范，涵盖 URL 与 HTTP 方法设计、状态码语义、统一响应体、请求校验、分页排序、异常映射、文件上传下载与 API 安全。设计新接口、评审现有 API、制定接口规范或检查接口是否符合 REST 最佳实践时使用。
---

# REST API 设计规范（跨语言通用）

## 何时使用与快速开始

设计新接口、评审现有 API、制定团队接口规范，或检查接口是否符合 REST 最佳实践时，使用本技能。本规范独立于任何项目框架或工作流，具体命名与包装类以项目内统一约定为准。

**快速开始**（按顺序查阅）：
1. 用 [一、URL 设计](#一url-设计) 和 [二、HTTP 方法语义](#二http-方法语义) 确定资源路径与 HTTP 方法
2. 用 [三、HTTP 状态码](#三http-状态码) 与 [四、统一响应体](#四统一响应体) 定状态码和响应格式
3. 用 [五、请求校验](#五请求校验) 与 [七、错误处理架构](#七错误处理架构) 补齐校验与异常映射
4. 涉及列表、分页、文件或安全时，查阅 [八、分页与排序](#八分页与排序)、[九、文件上传与下载](#九文件上传与下载) 和 [十、API 安全](#十api-安全)
5. 若要落地代码实现与分层职责，参见 design-code 技能

---

## 一、URL 设计

### 基础原则
- **名词复数**命名资源，不用动词。反例：`/getUser`、`/updateOrder`；正例：`GET /users/{id}`、`PUT /orders/{id}`
- 层级关系用路径嵌套：`/projects/{pid}/tasks/{tid}`，最多 3 级，更深用 query 参数
- 小写 + 短横线：`/report-records`，不用驼峰或下划线

### 资源建模

| 类型 | Method + URL | 说明 |
|------|-------------|------|
| 集合查询 | `GET /users` | 列表，可带筛选/分页参数 |
| 新增 | `POST /users` | Body 传资源数据 |
| 单个查询 | `GET /users/{id}` | 返回单个资源 |
| 全量更新 | `PUT /users/{id}` | Body 传完整字段 |
| 部分更新 | `PATCH /users/{id}` | Body 只传变更字段 |
| 删除 | `DELETE /users/{id}` | 返回 204 |
| 子资源 | `GET /users/{id}/orders` | 嵌套不超过 3 层 |
| 非 CRUD 动作 | `POST /orders/{id}/cancel` | 动词后缀挂在资源后 |

### 版本控制

| 方式 | 示例 | 推荐度 |
|------|------|--------|
| URL 路径 | `/api/v1/users` | 推荐：直观、易路由 |
| Header | `Accept: application/vnd.api.v2+json` | 可选：不污染 URL |
| Query 参数 | `/users?version=1` | 避免：破坏资源语义 |

Filter、排序、分页走 query 参数：`/users?status=active&page=1&size=20&sort=-created_at`

---

## 二、HTTP 方法语义

| 方法 | 语义 | 幂等 | 请求体 | 响应体 |
|------|------|------|--------|--------|
| `GET` | 读取 | 是 | 无 | 资源或列表 |
| `POST` | 创建/动作 | 否 | 资源数据 | 新建资源（含 ID） |
| `PUT` | 全量替换 | 是 | 完整资源 | 更新后的资源或空 |
| `PATCH` | 部分更新 | 否 | 变更字段 | 更新后的资源或空 |
| `DELETE` | 删除 | 是 | 无 | 空 (204) |

**规则**：
- `GET` 不修改资源，参数走 URL
- `POST/PUT/PATCH` 参数走 Body（JSON），不走 URL
- 禁止所有操作都用 `POST`，每种操作选对方法
- `PUT` 必须传全量字段，`PATCH` 只传变更字段
- `GET` 请求不携带 Body（某些客户端/代理会丢弃）

---

## 三、HTTP 状态码

### 必须使用的状态码

| 码 | 语义 | 何时返回 |
|----|------|----------|
| `200 OK` | 成功 | GET 查询、PUT/PATCH 更新 |
| `201 Created` | 已创建 | POST 创建成功，返回 `Location` 头 |
| `204 No Content` | 成功无体 | DELETE 成功、无需返回数据的操作 |
| `400 Bad Request` | 请求错误 | 参数校验失败、格式错误 |
| `401 Unauthorized` | 未认证 | Token 缺失/过期/无效 |
| `403 Forbidden` | 无权限 | 已认证但无权访问该资源 |
| `404 Not Found` | 不存在 | 资源不存在或不应暴露 |
| `409 Conflict` | 冲突 | 业务状态冲突（重复提交、版本冲突） |
| `422 Unprocessable Entity` | 语义错误 | 参数格式正确但业务上不可行 |
| `429 Too Many Requests` | 限流 | 超过频率限制 |
| `500 Internal Server Error` | 服务器错误 | 未预期异常，不暴露内部细节 |

**铁律**：`2xx` 不包含错误信息；`4xx/5xx` 的 Body 必须返回人类可读的错误描述（非堆栈）。

---

## 四、统一响应体

### 方案选择

项目应选择一种统一的响应封装格式，全项目保持一致。以下是两种常见风格：

**风格 A：业务码 + 消息**（本文后续示例统一采用此风格，`code: 0` 表示成功，非 0 为业务错误码）
```json
// 成功
{
  "code": 0,
  "message": "ok",
  "data": { "id": 1, "name": "Alice" }
}

// 错误
{
  "code": 10001,
  "message": "订单已提交，不可重复审批",
  "data": null
}
```

**风格 B：HTTP 状态码对齐**
```json
// 成功
{
  "code": 200,
  "message": "ok",
  "data": { "id": 1, "name": "Alice" }
}

// 错误
{
  "code": 409,
  "message": "订单已提交，不可重复审批",
  "data": null
}
```

### 列表响应
```json
{
  "code": 0,
  "data": [
    { "id": 1, "name": "Alice" },
    { "id": 2, "name": "Bob" }
  ]
}
```

### 分页响应
```json
{
  "code": 0,
  "data": {
    "records": [ ... ],
    "total": 150,
    "page": 1,
    "pageSize": 20,
    "totalPages": 8
  }
}
```

### 错误响应
```json
// HTTP/1.1 409 Conflict
{
  "code": 10001,
  "message": "订单已提交，不可重复审批",
  "data": null
}
```

**规则**：
- 顶层含统一的状态标识（`code`/`status`/`success`，选其一，项目内统一）
- `message` 对用户可读，不暴露内部细节
- `data` 为空列表时返回 `[]`，不返回 `null`
- 不要在 `data` 内部嵌套第二层状态标识
- HTTP 实际状态码（200/201/400/500…）仍需正确设置，响应体中的 code 字段可不与之对齐；若采用风格 B，则把上述所有示例中的 `code` 统一替换为对应 HTTP 状态码，不要混用两种风格

---

## 五、请求校验

### 校验层级

| 层 | 校验内容 | 失败返回 |
|----|----------|----------|
| 网关/中间件 | 认证、限流、CORS | 401 / 429 |
| 请求入口 | 类型、必填、格式、范围 | 400 |
| 业务层 | 权限、状态机、业务规则 | 403 / 409 / 422 |

### 校验规则声明（语言无关）

```
必填字段：非空（字符串非空串，数组非空，数字有值）
字符串长度：min ~ max（如 name: 1~100）
数值范围：min ~ max（如 age: 0~150）
枚举值：白名单（如 status: ["active","inactive"]）
格式：email / url / 正则（如 phone 匹配 ^1[3-9]\d{9}$）
嵌套对象：递归校验（如 order.items 里的每个 item）
批量操作：集合大小限制（如 ids: 最少 1 个，最多 200 个）
```

**通用做法**：定义校验规则 → 校验失败收集所有错误 → 一次返回（不要逐个字段报错）

### 校验错误响应
```json
// HTTP/1.1 400 Bad Request（风格 A 示例）
{
  "code": 10002,
  "message": "参数校验失败",
  "errors": [
    { "field": "name", "message": "名称不能为空" },
    { "field": "age", "message": "年龄必须在 0-150 之间" }
  ]
}
```

---

## 六、Endpoint Handler 设计

### 职责分离（语言无关）

| 层 | 允许 | 禁止 |
|----|------|------|
| Handler（Controller/Route） | 参数提取与校验、调用 Service、组装响应 | 业务逻辑、数据库操作、数据转换 |
| Service | 业务逻辑、事务、调用 Repository | 直接操作请求/响应对象 |
| Repository（Mapper/DAO） | 数据访问 | 业务逻辑 |

### 结构模板（伪代码）

```
// 列表查询
GET /api/v1/orders?page=1&size=20&status=active
handler:
  query = parse_and_validate(query_params)
  result = order_service.list(query)
  return 200, page_response(result)

// 详情
GET /api/v1/orders/{id}
handler:
  order = order_service.get_by_id(id)
  if not order: return 404
  return 200, order

// 创建
POST /api/v1/orders
handler:
  data = parse_and_validate(request_body)
  id = order_service.create(data)
  return 201, {id}, Location: /api/v1/orders/{id}

// 更新
PUT /api/v1/orders/{id}
handler:
  data = parse_and_validate(request_body)
  order_service.update(id, data)
  return 200

// 删除
DELETE /api/v1/orders/{id}
handler:
  order_service.delete(id)
  return 204

// 动作
POST /api/v1/orders/{id}/cancel
handler:
  order_service.cancel(id)
  return 200
```

**铁律**：
- Handler 不写业务逻辑，不直接操作数据库
- Handler 不做 try-catch，统一交给全局错误处理
- 简单参数（≤3 个）走 query/path；复杂参数走 Body DTO

分层职责、事务与异常落地实现见 design-code 技能。

---

## 七、错误处理架构

### 异常映射表（语言无关）

| 异常类型 | HTTP 状态码 | 说明 |
|----------|-------------|------|
| 参数校验失败 | 400 | 校验框架自动触发 |
| 认证失败 | 401 | Token 无效或过期 |
| 权限不足 | 403 | 有身份但无权访问 |
| 资源不存在 | 404 | ID 找不到 |
| 业务冲突 | 409 | 状态不允许、重复操作 |
| 业务不可行 | 422 | 数据合法但业务不通过 |
| 未预期异常 | 500 | 服务器内部错误 |

### 架构模式
```
异常传播路径:
Handler → Service → Repository
  ↓ 不捕获，向上抛出
  ↓
全局错误处理器
  ↓ 映射为 HTTP 响应
客户端 ← 状态码 + 错误消息
```

**规则**：
- 业务层抛语义化异常（如 `ConflictError`、`NotFoundError`）
- 全局错误处理器负责将异常类型映射为 HTTP 状态码
- 绝不向客户端返回堆栈信息、SQL 语句、内部路径
- 错误消息面向用户可读

---

## 八、分页与排序

### 请求参数约定

| 参数 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| `page` | int | 1 | 页码，从 1 开始 |
| `size` / `pageSize` | int | 20 | 每页条数 |
| `maxSize` | - | 100 | 硬上限，服务端强制 |
| `sort` | string | - | `field` 升序，`-field` 降序 |

### 响应格式
```json
{
  "code": 0,
  "data": {
    "records": [ ... ],
    "page": 1,
    "pageSize": 20,
    "total": 150,
    "totalPages": 8
  }
}
```

### 排序安全（必须）
- **排序字段必须服务端白名单校验**，禁止直接拼接 SQL/ORM 参数
- 前端传的 `sort` 字段映射到服务端合法字段集合，不匹配则报 400
- 默认排序：未传则按 `id DESC` 或 `created_at DESC`

---

## 九、文件上传与下载

### 上传（multipart/form-data）

```
POST /api/v1/documents/{docId}/attachments
Content-Type: multipart/form-data

Body:
  file: <binary>

服务端校验（必须）:
1. 文件非空
2. 大小 ≤ 上限（如 10MB）
3. 扩展名白名单（如 pdf, xlsx, docx, png, jpg）
4. 可选：MIME 类型校验、魔数校验
5. 存储用 UUID 重命名，不保留原始文件名
6. 路径与 URL 分离，不暴露服务器目录结构
```

```
Response 201:
{
  "code": 0,
  "data": {
    "fileId": "uuid-xxxx",
    "originalName": "report.pdf",
    "size": 204800,
    "url": "/api/v1/files/uuid-xxxx"
  }
}
```

### 下载

```
GET /api/v1/files/{fileId}

Response 200:
Content-Type: application/pdf
Content-Disposition: attachment; filename="report.pdf"
Body: <binary stream>
```

**规则**：
- 文件名需 URL Encode 处理中文
- Content-Type 根据实际文件类型设置，不要全部 `octet-stream`
- 下载前校验权限（不暴露文件 ID 枚举漏洞）

---

## 十、API 安全

### 认证鉴权
- 方案：JWT / OAuth2 / API Key，Header `Authorization: Bearer <token>`
- 敏感操作（删除/审批/导出）额外校验角色或权限
- Token 过期 → 401；权限不足 → 403

### 输入安全

| 威胁 | 通用防护 |
|------|----------|
| 注入（SQL/NoSQL/命令） | 参数化查询；动态字段走白名单 |
| XSS | 输出转义；Content-Type 正确设置 |
| 批量攻击 | 限制集合入参大小（`maxItems ≤ 200`） |
| 越权 | URL 里的资源 ID + 服务端归属校验 |
| 枚举漏洞 | 为防止 ID 枚举探测，可把"被禁止的资源"统一返回 404（防枚举场景）；常规鉴权仍按 403 返回，二者在项目中选定一种并保持一致 |

### 幂等设计
- `POST`：客户端生成幂等键 `Idempotency-Key` Header，服务端以此为键做去重。也可使用其他命名（如 `X-Idempotency-Key`），项目内统一即可
- `PUT`：天然幂等
- 状态机操作：提交前校验当前状态，不允许重复提交

### 频率限制
- 敏感接口（登录、短信、文件上传）加 Rate Limit
- 响应 429 时附加 `Retry-After` Header

---

## 十一、接口文档

- 标准格式：**OpenAPI 3.x**（Swagger），语言无关
- 每个接口标注：路径、方法、参数、请求体 Schema、响应 Schema、状态码
- 与代码同步维护，建议从注解/装饰器自动生成
- DTO 字段写 `description` + `example`

### 最小文档示例（OpenAPI 3.0）
```yaml
/users:
  get:
    summary: 用户列表
    parameters:
      - name: status
        in: query
        schema:
          type: string
          enum: [active, inactive]
      - name: page
        in: query
        schema:
          type: integer
          default: 1
    responses:
      '200':
        description: 成功
```

---

## 十二、跨语言适配要点

不同技术栈实现本文规范的映射：

| 概念 | Java/Spring | Python/FastAPI | Node/Express | Go/Gin | C#/ASP.NET |
|------|-------------|----------------|-------------|--------|------------|
| Handler | @RestController | @app.get() | app.get() | r.GET() | [ApiController] |
| 校验 | @Valid + JSR-380 | Pydantic Model | Joi / Zod | go-playground/validator | [Required]+DataAnnotations |
| 全局错误 | @ControllerAdvice | @app.exception_handler | error middleware | r.Use(middleware) | IExceptionFilter |
| 文档 | SpringDoc | FastAPI 内置 | swagger-jsdoc | swaggo/swag | Swashbuckle |
| ORM | MyBatis / JPA | SQLAlchemy | Prisma / Knex | GORM | Entity Framework |

---

## 严禁清单

- URL 用动词（`/getUser`）| 所有操作都用 POST
- 响应码与含义不匹配（创建返回 200、错误返回 200）
- 空列表返回 null | 分页参数无硬上限
- 错误响应暴露堆栈 | 排序/表名字段不经白名单校验直拼 SQL
- 文件上传不校验类型和大小 | 文件下载不校验权限
- Handler 写业务逻辑 | Handler 内 try-catch 兜底