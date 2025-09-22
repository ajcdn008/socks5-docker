#!/usr/bin/env bash
set -e

USER="myuser"       # 修改成你自己的账号
PASS="myp@ss"       # 修改成你自己的密码
PORT=1080           # 修改成你自己的端口

# 安装 Docker（如果没有）
if ! command -v docker >/dev/null 2>&1; then
  echo "安装 Docker..."
  yum install -y yum-utils device-mapper-persistent-data lvm2 || true
  yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo || true
  yum install -y docker-ce docker-ce-cli containerd.io || true
  systemctl enable docker
  systemctl start docker
fi

# 部署 SOCKS5
docker rm -f socks5 >/dev/null 2>&1 || true
docker run -d --name socks5 --restart=always \
  -p ${PORT}:1080 \
  -e PROXY_USER=${USER} \
  -e PROXY_PASSWORD=${PASS} \
  serjs/go-socks5

echo "======================================="
echo "SOCKS5 部署完成 ✅"
echo "Server: $(curl -s ifconfig.me)"
echo "Port:   ${PORT}"
echo "User:   ${USER}"
echo "Pass:   ${PASS}"
echo "======================================="
