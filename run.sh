#!/usr/bin/with-contenv bashio

# ============================================================================
# ACME SSL Certificate Manager for Home Assistant
# 支持阿里云DNS自动验证，多域名证书申请
# ============================================================================

set -e

# 加载配置
CONFIG_PATH=/data/options.json

ALI_KEY=$(bashio::config 'ali_key')
ALI_SECRET=$(bashio::config 'ali_secret')
EMAIL=$(bashio::config 'email')
CERT_OUTPUT_DIR=$(bashio::config 'cert_output_dir')
ACME_SERVER=$(bashio::config 'acme_server')
RENEW_DAYS=$(bashio::config 'renew_days')

# 获取域名列表
DOMAINS=$(bashio::config 'domains')

# 日志函数
log_info() {
    bashio::log.info "$1"
}

log_error() {
    bashio::log.error "$1"
}

log_warning() {
    bashio::log.warning "$1"
}

# 检查必要配置
check_config() {
    log_info "检查配置..."
    
    if [ -z "$ALI_KEY" ]; then
        log_error "阿里云 AccessKey ID 未配置！"
        exit 1
    fi
    
    if [ -z "$ALI_SECRET" ]; then
        log_error "阿里云 AccessKey Secret 未配置！"
        exit 1
    fi
    
    if [ -z "$EMAIL" ]; then
        log_error "邮箱地址未配置！"
        exit 1
    fi
    
    # 检查域名数量
    DOMAIN_COUNT=$(echo "$DOMAINS" | jq 'length')
    if [ "$DOMAIN_COUNT" -eq 0 ]; then
        log_error "未配置任何域名！"
        exit 1
    fi
    
    log_info "配置检查通过，共 $DOMAIN_COUNT 个域名需要申请证书"
}

# 初始化 acme.sh
init_acme() {
    log_info "初始化 acme.sh..."
    
    # 设置阿里云 API 密钥
    export Ali_Key="$ALI_KEY"
    export Ali_Secret="$ALI_SECRET"
    
    # 保存到 acme.sh 配置
    /root/.acme.sh/acme.sh --set-ali-key "$ALI_KEY" "$ALI_SECRET" || true
    
    # 设置默认 CA
    case "$ACME_SERVER" in
        "letsencrypt")
            /root/.acme.sh/acme.sh --set-default-ca --server letsencrypt
            log_info "已设置 Let's Encrypt 为默认 CA"
            ;;
        "zerossl")
            /root/.acme.sh/acme.sh --set-default-ca --server zerossl
            log_info "已设置 ZeroSSL 为默认 CA"
            ;;
        "buypass")
            /root/.acme.sh/acme.sh --set-default-ca --server buypass
            log_info "已设置 Buypass 为默认 CA"
            ;;
        *)
            log_warning "未知的 CA 服务器: $ACME_SERVER，使用默认 Let's Encrypt"
            /root/.acme.sh/acme.sh --set-default-ca --server letsencrypt
            ;;
    esac
    
    # 更新账号邮箱
    /root/.acme.sh/acme.sh --update-account --accountemail "$EMAIL" || true
}

# 申请单个域名证书
issue_certificate() {
    local domain="$1"
    local cert_dir="${CERT_OUTPUT_DIR}/${domain}"
    
    log_info "=========================================="
    log_info "开始处理域名: $domain"
    log_info "=========================================="
    
    # 创建证书目录
    mkdir -p "$cert_dir"
    
    # 设置环境变量
    export Ali_Key="$ALI_KEY"
    export Ali_Secret="$ALI_SECRET"
    
    # 检查是否已有证书且是否需要续期
    local cert_file="${cert_dir}/fullchain.cer"
    local key_file="${cert_dir}/${domain}.key"
    
    if [ -f "$cert_file" ] && [ -f "$key_file" ]; then
        log_info "发现已有证书，检查是否需要续期..."
        
        # 检查证书有效期
        local expire_days
        expire_days=$(/root/.acme.sh/acme.sh --check-cert-days "$cert_file" 2>/dev/null || echo "0")
        
        if [ "$expire_days" -gt "$RENEW_DAYS" ]; then
            log_info "证书有效期还有 $expire_days 天，无需续期"
            return 0
        else
            log_info "证书有效期仅剩 $expire_days 天，需要续期"
        fi
    fi
    
    # 申请/续期证书
    log_info "正在为 $domain 申请证书..."
    
    if /root/.acme.sh/acme.sh --issue --dns dns_ali -d "$domain" --keylength ec-256; then
        log_info "证书申请成功！"
        
        # 安装证书到指定目录（nginx 格式）
        log_info "安装证书到 $cert_dir ..."
        
        /root/.acme.sh/acme.sh --install-cert -d "$domain" \
            --ecc \
            --cert-file "$cert_dir/cert.pem" \
            --key-file "$cert_dir/key.pem" \
            --fullchain-file "$cert_dir/fullchain.pem" \
            --reloadcmd "echo 'Certificate installed for $domain'"
        
        # 同时生成 nginx 常用的文件名格式
        cp "$cert_dir/fullchain.pem" "$cert_dir/${domain}.cer" 2>/dev/null || true
        cp "$cert_dir/key.pem" "$cert_dir/${domain}.key" 2>/dev/null || true
        
        log_info "证书已成功安装到: $cert_dir"
        log_info "证书文件列表:"
        ls -la "$cert_dir"
        
    else
        log_error "域名 $domain 证书申请失败！"
        return 1
    fi
}

# 主函数
main() {
    log_info "=========================================="
    log_info "ACME SSL Certificate Manager 启动"
    log_info "=========================================="
    
    # 检查配置
    check_config
    
    # 初始化 acme.sh
    init_acme
    
    # 确保输出目录存在
    mkdir -p "$CERT_OUTPUT_DIR"
    
    # 遍历域名列表申请证书
    local success_count=0
    local fail_count=0
    local domain_count
    domain_count=$(echo "$DOMAINS" | jq 'length')
    
    for i in $(seq 0 $((domain_count - 1))); do
        domain=$(echo "$DOMAINS" | jq -r ".[$i].domain")
        
        if [ -n "$domain" ] && [ "$domain" != "null" ]; then
            if issue_certificate "$domain"; then
                ((success_count++))
            else
                ((fail_count++))
            fi
        fi
    done
    
    # 输出统计
    log_info "=========================================="
    log_info "证书申请完成"
    log_info "成功: $success_count 个"
    log_info "失败: $fail_count 个"
    log_info "=========================================="
    
    # 设置定时续期任务
    log_info "设置自动续期定时任务..."
    
    # 创建续期脚本
    cat > /usr/local/bin/renew-certs.sh << RENEW_SCRIPT
#!/bin/bash
export Ali_Key="${ALI_KEY}"
export Ali_Secret="${ALI_SECRET}"
/root/.acme.sh/acme.sh --cron --home /root/.acme.sh
RENEW_SCRIPT
    chmod +x /usr/local/bin/renew-certs.sh
    
    # 设置 cron 任务（每天检查一次）
    echo "0 2 * * * /usr/local/bin/renew-certs.sh >> /var/log/acme-renew.log 2>&1" | crontab -
    
    log_info "定时续期任务已设置（每天凌晨2点检查）"
    
    if [ $fail_count -gt 0 ]; then
        exit 1
    fi
    
    log_info "所有任务完成！"
}

# 执行主函数
main "$@"
