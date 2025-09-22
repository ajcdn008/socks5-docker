#!/usr/bin/env bash
set -e

USER="${USER:-proxyuser}"      # 可用 env 覆盖：USER=xx bash <(curl ...)
PASS="${PASS:-proxypass}"      # 同理：PASS=xx
PORT="${PORT:-1080}"           # 同理：PORT=xxxx
WHITELIST="${WHITELIST:-1}"    # 1=启用白名单，仅当前公网IP可访问；0=不限制

# 安装 Docker（如无）
if ! command -v docker >/dev/null 2>&1; then
  yum install -y yum-utils device-mapper-persistent-data lvm2 || true
  yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo || true
  yum install -y docker-ce docker-ce-cli containerd.io || true
  systemctl enable docker
  systemctl start docker
fi

# 写配置
mkdir -p /opt/dante
cat >/opt/dante/danted.conf <<EOF
logoutput: stderr
internal: 0.0.0.0 port = ${PORT}
external: eth0
method: username
user.notprivileged: nobody
client pass { from: 0.0.0.0/0 to: 0.0.0.0/0 log: connect disconnect error }
pass { from: 0.0.0.0/0 to: 0.0.0.0/0 protocol: tcp udp }
EOF

# 起容器
docker rm -f dante >/dev/null 2>&1 || true
docker run -d --name dante --restart=always \
  -p ${PORT}:${PORT} \
  -v /opt/dante/danted.conf:/etc/danted.conf \
  wernight/dante >/dev/null

# 容器内创建认证用户
docker exec dante bash -lc "id ${USER} >/dev/null 2>&1 || useradd ${USER}"
docker exec dante bash -lc "echo '${USER}:${PASS}' | chpasswd"

# 白名单（独享）
if [ "${WHITELIST}" = "1" ]; then
  MYIP=$(curl -s ifconfig.me)
  if systemctl is-active --quiet firewalld; then
    firewall-cmd --permanent --remove-port=${PORT}/tcp >/dev/null 2>&1 || true
    firewall-cmd --permanent --add-rich-rule="rule family=ipv4 source address=${MYIP}/32 port port=${PORT} protocol=tcp accept"
    firewall-cmd --reload
  else
    iptables -D INPUT -p tcp --dport ${PORT} -j ACCEPT >/dev/null 2>&1 || true
    iptables -I INPUT -p tcp --dport ${PORT} -s ${MYIP} -j ACCEPT
    iptables -I INPUT -p tcp --dport ${PORT} -j DROP
    service iptables save >/dev/null 2>&1 || true
  fi
fi

echo "======================================="
echo "SOCKS5 已部署（Dante）"
echo "Server: $(curl -s ifconfig.me)"
echo "Port:   ${PORT}"
echo "User:   ${USER}"
echo "Pass:   ${PASS}"
[ "${WHITELIST}" = "1" ] && echo "Whitelist: 当前公网 IP 已生效"
echo "======================================="
