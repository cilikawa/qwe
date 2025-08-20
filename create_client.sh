#!/bin/bash
# 生成客户端配置文件

echo "生成客户端配置文件..."

# 获取服务器公网IP
SERVER_IP=$(curl -s ifconfig.me)

# 创建客户端配置文件
cat > /etc/openvpn/client/client1.ovpn << EOF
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
$(cat /etc/openvpn/client/ca.crt)
</ca>

<cert>
$(cat /etc/openvpn/client/client1.crt)
</cert>

<key>
$(cat /etc/openvpn/client/client1.key)
</key>

<tls-auth>
$(cat /etc/openvpn/client/ta.key)
</tls-auth>
EOF

echo "客户端配置文件已创建: /etc/openvpn/client/client1.ovpn"
echo "请将此文件下载到Windows客户端使用"
echo "服务器IP地址: $SERVER_IP"

