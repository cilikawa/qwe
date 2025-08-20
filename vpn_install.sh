#!/bin/bash
# VPN服务器安装脚本

echo "开始安装VPN服务器..."

# 更新系统
apt update && apt upgrade -y
apt install -y openvpn easy-rsa curl wget ufw

# 创建目录
mkdir -p /etc/openvpn/easy-rsa
mkdir -p /etc/openvpn/server
mkdir -p /etc/openvpn/client

# 复制easy-rsa
cp -r /usr/share/easy-rsa/* /etc/openvpn/easy-rsa/
cd /etc/openvpn/easy-rsa

# 创建vars文件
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
./easyrsa init-pki
./easyrsa build-ca nopass
./easyrsa build-server-full server nopass
./easyrsa build-client-full client1 nopass
./easyrsa gen-dh
openvpn --genkey secret ta.key

# 复制证书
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
echo 'net.ipv4.ip_forward=1' >> /etc/sysctl.conf
sysctl -p

# 配置防火墙
ufw allow 1194/udp
ufw allow 22/tcp
ufw --force enable

# 启动服务
systemctl enable openvpn@server
systemctl start openvpn@server

echo "VPN服务器安装完成！"
echo "客户端配置文件位置: /etc/openvpn/client/client1.ovpn"

