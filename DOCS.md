## ACME SSL Certificate Manager

基于 acme.sh 的 SSL 证书自动申请与管理 Home Assistant 插件，支持阿里云 DNS 自动验证。

### 功能特点

- 支持 **阿里云 DNS** 自动验证
- 支持多域名证书申请，每个域名独立证书
- 自动设置定时续期任务
- 证书输出为 **Nginx 兼容格式**
- 支持 Let's Encrypt、ZeroSSL、Buypass 等 CA

### 配置说明

#### 必填配置

| 配置项 | 说明 |
|--------|------|
| `ali_key` | 阿里云 AccessKey ID |
| `ali_secret` | 阿里云 AccessKey Secret |
| `email` | 用于证书申请的邮箱地址 |
| `domains` | 需要申请证书的域名列表 |

#### 可选配置

| 配置项 | 默认值 | 说明 |
|--------|--------|------|
| `cert_output_dir` | `/ssl_certs` | 证书输出目录 |
| `acme_server` | `letsencrypt` | CA 服务器 (letsencrypt/zerossl/buypass) |
| `renew_days` | `60` | 续期阈值天数 |

### 目录挂载

插件会自动挂载 Home Assistant 的 `share` 目录到容器内的 `/ssl_certs`。你需要在 Home Assistant 主机上配置挂载目录。

证书文件将保存在：
```
/share/acme_ssl/
├── example.com/
│   ├── cert.pem       # 证书文件
│   ├── key.pem        # 私钥文件
│   ├── fullchain.pem  # 完整证书链
│   ├── example.com.cer
│   └── example.com.key
└── another.com/
    └── ...
```

### 使用示例

#### 配置示例

```yaml
ali_key: "LTAI4xxxxxxxxxxxxxx"
ali_secret: "xxxxxxxxxxxxxxxxxxxxxxxx"
email: "your@email.com"
domains:
  - domain: "example.com"
  - domain: "www.example.com"
  - domain: "api.example.com"
cert_output_dir: "/ssl_certs"
acme_server: "letsencrypt"
renew_days: 60
```

#### Nginx 配置示例

```nginx
server {
    listen 443 ssl;
    server_name example.com;
    
    ssl_certificate /share/acme_ssl/example.com/fullchain.pem;
    ssl_certificate_key /share/acme_ssl/example.com/key.pem;
    
    # ... 其他配置
}
```

### 阿里云 AccessKey 获取

1. 登录阿里云控制台
2. 访问 [AccessKey 管理页面](https://ram.console.aliyun.com/manage/ak)
3. 创建 AccessKey 或使用现有的
4. 确保 AccessKey 有 DNS 解析的权限

### 注意事项

1. 首次运行前请确保域名已在阿里云 DNS 解析
2. AccessKey 建议使用 RAM 子账号，仅授予 DNS 解析权限
3. 证书有效期通常为 90 天，插件会自动检查续期
4. 每天凌晨 2 点自动检查证书续期

### 故障排除

如果证书申请失败，请检查：

1. AccessKey 是否正确
2. AccessKey 是否有 DNS 解析权限
3. 域名是否在阿里云 DNS 解析
4. 查看日志获取详细错误信息
