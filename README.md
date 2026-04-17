# ACME SSL Certificate Manager

[![Home Assistant](https://img.shields.io/badge/Home%20Assistant-Addon-blue)](https://www.home-assistant.io/)
[![ACME](https://img.shields.io/badge/ACME-sh-green)](https://github.com/acmesh-official/acme.sh)
[![Aliyun DNS](https://img.shields.io/badge/Aliyun-DNS-blue)](https://help.aliyun.com/product/29737.html)

基于 acme.sh 的 SSL 证书自动申请与管理 Home Assistant 插件，支持阿里云 DNS 自动验证。

## 功能特点

✅ **阿里云 DNS 自动验证** - 通过 AccessKey 自动添加 TXT 记录验证域名
✅ **多域名支持** - 支持配置多个域名，每个域名独立申请证书
✅ **Nginx 格式输出** - 证书输出为 `fullchain.pem` + `key.pem` 格式
✅ **自动续期** - 设置 cron 任务每天检查证书有效期
✅ **多 CA 支持** - 支持 Let's Encrypt、ZeroSSL、Buypass 等证书颁发机构
✅ **安全可靠** - 使用 ECC 密钥（ec-256），更安全高效

## 安装方法

1. 在 Home Assistant 中打开 **Supervisor → Add-on Store → ⋯ → Repositories**
2. 添加仓库 URL: `https://github.com/msxzm/homeassistant-acme-addon`
3. 刷新插件列表
4. 找到 **ACME SSL Certificate Manager** 并安装
5. 配置后启动插件

## 配置说明

### 必填配置项

| 配置项 | 说明 |
|--------|------|
| `ali_key` | 阿里云 AccessKey ID |
| `ali_secret` | 阿里云 AccessKey Secret |
| `email` | 用于证书申请的邮箱地址 |
| `domains` | 需要申请证书的域名列表 |

### 可选配置项

| 配置项 | 默认值 | 说明 |
|--------|--------|------|
| `cert_output_dir` | `/ssl_certs` | 证书输出目录 |
| `acme_server` | `letsencrypt` | CA 服务器 (letsencrypt/zerossl/buypass) |
| `renew_days` | `60` | 续期阈值天数 |

## 配置示例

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

## 证书位置

证书保存在 Home Assistant 的 `/share/` 目录下：

```
/share/acme_ssl/
├── example.com/
│   ├── fullchain.pem  # Nginx 证书文件
│   └── key.pem        # Nginx 私钥文件
└── www.example.com/
    ├── fullchain.pem
    └── key.pem
```

## Nginx 配置示例

```nginx
server {
    listen 443 ssl;
    server_name example.com;
    
    ssl_certificate /share/acme_ssl/example.com/fullchain.pem;
    ssl_certificate_key /share/acme_ssl/example.com/key.pem;
    
    # SSL 安全配置
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256;
    ssl_prefer_server_ciphers off;
    
    # ... 其他配置
}
```

## 阿里云 AccessKey 获取

1. 登录 [阿里云控制台](https://home.console.aliyun.com/)
2. 访问 [AccessKey 管理页面](https://ram.console.aliyun.com/manage/ak)
3. 创建新的 AccessKey 或使用现有 AccessKey
4. **重要**: 为 AccessKey 授予 DNS 解析权限

## 注意事项

⚠️ **首次运行前请确保**：
- 域名已在阿里云 DNS 解析
- AccessKey 已正确配置并有 DNS 权限
- Home Assistant 主机已挂载 `/share` 目录

⚠️ **安全建议**：
- 使用 RAM 子账号创建 AccessKey
- 仅授予 `DNSFullAccess` 权限
- 不要在公共场合泄露 AccessKey

## 故障排除

如果证书申请失败，请检查：

1. AccessKey 是否正确且未过期
2. AccessKey 是否有 DNS 解析权限
3. 域名是否在阿里云 DNS 正确解析
4. 查看插件日志获取详细错误信息

## 贡献

欢迎提交 Issues 和 Pull Requests！

## 许可证

MIT License