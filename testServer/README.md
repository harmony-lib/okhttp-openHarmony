# OHOS Axios/HTTP 测试服务器

OpenHarmony HTTP/HTTPS 测试服务器，支持多种 HTTP 方法、TLS 版本和文件操作。

## 📋 功能特性

- ✅ **HTTP 方法**: GET, POST, PUT, PATCH, DELETE
- ✅ **文件上传/下载**: 支持文件传输
- ✅ **重定向/延迟**: 测试特殊场景
- ✅ **TLS/HTTPS**: 多种 TLS 配置
- ✅ **HTTP/2**: HTTP/2 协议支持

## 🚀 快速开始

### 安装依赖

```bash
npm install
```

### 启动服务器

```bash
npm start
```

## 📡 服务器端口

| 端口 | 协议 | 说明 |
|------|------|------|
| 4000 | HTTP | 标准 HTTP 服务 |
| 4001 | HTTPS | 基础 HTTPS |
| 4002 | HTTPS | 双向认证 (带密码) |
| 4003 | HTTPS | 双向认证 (无密码) |
| 4004 | HTTPS | TLS 1.2 |
| 4005 | HTTP/2 | HTTP/2 over TLS |

## 🔗 API 端点

### 访问主页
在浏览器中输入 `http://localhost:4000` 访问主页

### HTTP 方法测试

- `GET /tpc/get` - GET 请求
- `POST /tpc/post` - POST 请求
- `PUT /tpc/put` - PUT 请求
- `PATCH /tpc/patch` - PATCH 请求
- `DELETE /tpc/delete` - DELETE 请求
- `GET /tpc/getDelay` - 延迟响应 (8秒)
- `GET /tpc/redirect` - 重定向测试
- `POST /tpc/upload` - 文件上传
- `GET /tpc/download` - 文件下载

### 测试示例

```bash
# GET 请求
curl http://localhost:4000/tpc/get

# POST 请求
curl -X POST http://localhost:4000/tpc/post \
  -H "Content-Type: application/json" \
  -d '{"key": "value"}'

# 文件上传
curl -X POST http://localhost:4000/tpc/upload \
  -F "file=@/path/to/file.txt"

# 文件下载 (请确保 upload 目录下有文件)
curl http://localhost:4000/tpc/download -o downloaded_file
```

## 🔐 HTTPS 测试

### 生成测试证书

在项目根目录运行：

```bash
# 使用自动化脚本（推荐）
cd ../..
chmod +x generate_test_certs.sh
./generate_test_certs.sh

# 或快速生成（单条命令）
mkdir -p ../../cert && cd ../../cert
openssl req -x509 -newkey rsa:2048 -nodes \
  -keyout server.key -out server.crt -days 365 \
  -subj "/CN=localhost"
```

### HTTPS 测试示例

```bash
# 基础 HTTPS (端口 4001)
curl https://localhost:4001/tpc/get --insecure

# 双向认证 (端口 4002, 需要客户端证书)
curl https://localhost:4002/tpc/get \
  --cert ../../cert/client.crt \
  --key ../../cert/client.key \
  --cacert ../../cert/ca.crt

# TLS 1.2 (端口 4004)
curl https://localhost:4004/tpc/get --tlsv1.2 --insecure

# HTTP/2 (端口 4005)
curl https://localhost:4005/tpc/get --http2 --insecure
```

## 📝 注意事项

- 文件下载功能需要先上传文件到 `upload` 目录
- HTTPS 服务器需要证书文件 (位于 `../../cert/`)
- 如果证书不存在，HTTPS 服务器将启动失败但不影响 HTTP 服务器
- 测试证书为自签名证书，需使用 `--insecure` 参数
