#!/bin/bash
# 一键部署VPN服务器脚本

echo "=========================================="
echo "阿里云ECS VPN服务器一键部署脚本"
echo "=========================================="

# 检查是否为root用户
if [[ $EUID -ne 0 ]]; then
   echo "错误: 此脚本需要root权限运行"
   echo "请使用: sudo $0"
   exit 1
fi

# 更新系统
echo "正在更新系统..."
apt update && apt upgrade -y

# 安装必要软件
echo "正在安装OpenVPN和相关软件..."
apt install -y openvpn easy-rsa curl wget ufw

# 创建目录结构
echo "正在创建目录结构..."
mkdir -p /etc/openvpn/{easy-rsa,server,client}

# 复制easy-rsa工具
echo "正在配置证书工具..."
cp -r /usr/share/easy-rsa/* /etc/openvpn/easy-rsa/
cd /etc/openvpn/easy-rsa

# 创建证书配置
cat > vars << EOF
export EASYRSA_REQ_COUNTRY="CN"
export EASYRSA_REQ_PROVINCE="Beijing"
export EASYRSA_REQ_CITY="Beijing"
export EASYRSA_REQ_ORG="VPN Server"
export EASYRSA_REQ_EMAIL="admin@example.com"
export EASYRSA_REQ_OU="VPN"
export EASYRSA_KEY_SIZE=2048
export EASYRSA_ALGO=rsa
export EASYRSA_CA_EXPIRE=3650
export EASYRSA_CERT_EXPIRE=3650
EOF

# 生成证书
echo "正在生成证书..."
./easyrsa init-pki
./easyrsa build-ca nopass
./easyrsa build-server-full server nopass
./easyrsa build-client-full client1 nopass
./easyrsa gen-dh
openvpn --genkey secret ta.key

# 复制证书到相应目录
echo "正在配置证书..."
cp pki/ca.crt /etc/openvpn/server/
cp pki/issued/server.crt /etc/openvpn/server/
cp pki/private/server.key /etc/openvpn/server/
cp pki/dh.pem /etc/openvpn/server/
cp ta.key /etc/openvpn/server/

cp pki/issued/client1.crt /etc/openvpn/client/
cp pki/private/client1.key /etc/openvpn/client/
cp pki/ca.crt /etc/openvpn/client/
cp ta.key /etc/openvpn/client/

# 创建服务器配置
echo "正在创建服务器配置..."
cat > /etc/openvpn/server/server.conf << EOF
port 1194
proto udp
dev tun
ca ca.crt
cert server.crt
key server.key
dh dh.pem
auth SHA256
cipher AES-256-CBC
server 10.8.0.0 255.255.255.0
ifconfig-pool-persist ipp.txt
push "redirect-gateway def1 bypass-dhcp"
push "dhcp-option DNS 8.8.8.8"
push "dhcp-option DNS 8.8.4.4"
keepalive 10 120
tls-auth ta.key 0
key-direction 0
user nobody
group nogroup
persist-key
persist-tun
status openvpn-status.log
verb 3
explicit-exit-notify 1
EOF

# 启用IP转发
echo "正在启用IP转发..."
echo 'net.ipv4.ip_forward=1' >> /etc/sysctl.conf
sysctl -p

# 配置防火墙
echo "正在配置防火墙..."
ufw allow 1194/udp
ufw allow 22/tcp
ufw --force enable

# 启动OpenVPN服务
echo "正在启动OpenVPN服务..."
systemctl enable openvpn@server
systemctl start openvpn@server

# 生成客户端配置
echo "正在生成客户端配置..."
cd /etc/openvpn/client
SERVER_IP=$(curl -s ifconfig.me)

cat > client1.ovpn << EOF
client
dev tun
proto udp
remote $SERVER_IP 1194
resolv-retry infinite
nobind
persist-key
persist-tun
remote-cert-tls server
cipher AES-256-CBC
auth SHA256
key-direction 1
verb 3

<ca>
$(cat ca.crt)
</ca>

<cert>
$(cat client1.crt)
</cert>

<key>
$(cat client1.key)
</key>

<tls-auth>
$(cat ta.key)
</tls-auth>
EOF

# 显示完成信息
echo "=========================================="
echo "VPN服务器部署完成！"
echo "=========================================="
echo "服务器信息："
echo "- 服务器IP: $SERVER_IP"
echo "- VPN端口: 1194 (UDP)"
echo "- 内网段: 10.8.0.0/24"
echo ""
echo "客户端配置文件位置:"
echo "/etc/openvpn/client/client1.ovpn"
echo ""
echo "下载客户端配置文件到Windows电脑："
echo "scp root@$SERVER_IP:/etc/openvpn/client/client1.ovpn C:\\Users\\你的用户名\\Desktop\\"
echo ""
echo "服务状态检查："
echo "systemctl status openvpn@server"
echo ""
echo "查看连接日志："
echo "tail -f /var/log/openvpn/openvpn.log"
echo "=========================================="

