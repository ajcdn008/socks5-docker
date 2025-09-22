#!/usr/bin/env bash
set -e

PORT="${PORT:-1080}"   # 默认端口 1080，可以在执行时用 PORT=xxxx 覆盖

echo "=== 安装 Docker (如无) ==="
if ! command -v docker >/dev/null 2>&1; then
  yum install -y yum-utils device-mapper-persistent-data lvm2 || true
  yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo || true
  yum install -y docker-ce docker-ce-cli containerd.io || true
  systemctl enable docker
  systemctl start docker
fi

echo "=== 写 Dante 配置 ==="
mkdir -p /opt/dante
cat >/opt/dante/danted.conf <<EOF
logoutput: stderr
internal: 0.0.0.0 port = ${PORT}
external: eth0
method: none   # 不启用认证
user.notprivileged: nobody
client pass { from: 0.0.0.0/0 to: 0.0.0.0/0 log: connect disconnect error }
pass { from: 0.0.0.0/0 to: 0.0.0.0/0 protocol: tcp udp }
EOF

echo "=== 启动 Dante 容器 ==="
docker rm -f dante >/dev/null 2>&1 || true
docker run -d --name dante --restart=always \
  -p ${PORT}:${PORT} \
  -v /opt/dante/danted.conf:/etc/danted.conf \
  wernight/dante

echo "======================================="
echo "SOCKS5 已部署 (无账号密码)"
echo "Server: $(curl -s ifconfig.me)"
echo "Port:   ${PORT}"
echo "======================================="
