ARG BUILD_FROM
FROM $BUILD_FROM

# 安装必要的依赖
RUN \
    apk add --no-cache \
        curl \
        openssl \
        socat \
        cronie

# 安装 acme.sh
RUN curl https://get.acme.sh | sh -s email=default@example.com

# 设置 acme.sh 环境
ENV ACME_HOME=/root/.acme.sh
ENV PATH="${ACME_HOME}:${PATH}"

# 创建证书输出目录
RUN mkdir -p /ssl_certs

# 复制运行脚本
COPY run.sh /
RUN chmod a+x /run.sh

CMD [ "/run.sh" ]
