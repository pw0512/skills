# 文件存储（MinIO / StorageApi）

## 一、架构认知

平台自带 **storage 存储服务**（默认不显示在架构图；可在 `/mode/service/service-acl.json` 把 `storage.disabled` 设为 `false` 显示），后端通过它与 **MinIO 对象存储**交互。MinIO 兼容 S3 API，用于图片、视频、附件等非结构化数据。**不要自己拼 MinIO 连接参数。**

## 二、常规附件：StorageApi（首选）

```java
StorageApi storageApi = StorageClient.getInstance();       // com.justep.clients.StorageClient
// StorageClient.getInstance(RequestType.APPLICTION_JSON)  // 打包下载必须用这个
// StorageClient.getInstance(ServiceUtil.getServiceUrl(ContextUtil.getServiceName())) // 指定服务
```

| 操作 | 方法 | 请求类型 |
|---|---|---|
| 上传 | `postObject(InputStream userfile, String storeFileName[, ...])` | `NORMAL` 或空 |
| 下载 / 预览 | `getFileAsFeignResponse(storeFileName, realFileName)` → `Response` | `NORMAL` |
| 删除 | `removeObject(storeFileName)` | `NORMAL` |
| 打包下载 | `getBatchZipStreamAsFeignResponse(JSONArray files, zipFileName)` | **`APPLICTION_JSON`**（注意平台拼写） |

- `storeFileName` 推荐格式：`/{yyyy}/{MM}/{dd}/anoy_{文件名}`，用 UUID + 扩展名防重名。
- 给前端的文件地址统一走 `this.getServiceUrl("/main/...")`，不要返回内网地址。

## 三、上传：必须自定义 Controller

服务模型的请求参数**不支持文件**，所以文件上传只能写在自定义 Controller 里。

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

- 返回类型遵循手写 Controller 口径：`CommonResponse<Object>`（无内容用 `CommonResponse<Void>`）。
- 需要补平台响应头时用 `ServiceResponseUtils.getSystemHeader()` / `getCacheControlHeader()` / `getJsonContentTypeHeader()`。

## 四、下载：直接写响应流

下载 / 预览要往响应里写二进制流，无法包进 `CommonResponse`。按平台既有写法处理：把 `Response.body().asInputStream()` 写入 `SpringWebUtil.getResponse().getOutputStream()`，按需设置 `Content-Type`、`Content-Disposition`（文件名用 `URLEncoder.encode(..., "UTF-8")`），方法返回 `void`。

> 这类「流式接口」是返回口径的既定例外。新建此类接口前先与用户确认签名形式，不要自行放宽其他接口的 `CommonResponse<Object>` 约定。

## 五、原生 MinIO 客户端（bucket 级 / 批量删除）

```java
import storage.util.MinioClientFactory;
import io.minio.MinioClient;

@Autowired MinioClientFactory minioClientFactory;

HttpServletRequest request = SpringWebUtil.getRequest();
MinioClient minioClient = minioClientFactory.getMinioClient(request);
// bucketExists / makeBucket / listObjects / putObject / getObject / statObject / removeObject / removeBucket
```

适用于按日期建 bucket、批量清理临时文件这类 StorageApi 不覆盖的操作。管理入口：企业门户 → 资源 → 对象存储管理。

## 六、临时文件

多实例部署**不能把文件写在应用内部目录**。两种方案：

1. 共享存储 `/storage/data`（文件多时有性能问题）；
2. 对象存储（MinIO）。

按日期建目录 / bucket，上传前清理昨天的数据。
