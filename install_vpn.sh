#!/bin/bash

# VPN服务器自动安装脚本
# 适用于Ubuntu 20.04/CentOS 8系统
# 作者：AI助手

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 打印带颜色的消息
print_message() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 检查是否为root用户
check_root() {
    if [[ $EUID -ne 0 ]]; then
        print_error "此脚本需要root权限运行"
        exit 1
    fi
}

# 检测操作系统
detect_os() {
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        OS=$NAME
        VER=$VERSION_ID
    else
        print_error "无法检测操作系统"
        exit 1
    fi
    
    print_message "检测到操作系统: $OS $VER"
}

# 更新系统包
update_system() {
    print_message "更新系统包..."
    
    if [[ "$OS" == *"Ubuntu"* ]]; then
        apt update && apt upgrade -y
        apt install -y curl wget ufw
    elif [[ "$OS" == *"CentOS"* ]] || [[ "$OS" == *"Rocky"* ]]; then
        yum update -y
        yum install -y curl wget firewalld
    else
        print_error "不支持的操作系统: $OS"
        exit 1
    fi
}

# 安装OpenVPN
install_openvpn() {
    print_message "安装OpenVPN..."
    
    if [[ "$OS" == *"Ubuntu"* ]]; then
        apt install -y openvpn easy-rsa
    elif [[ "$OS" == *"CentOS"* ]] || [[ "$OS" == *"Rocky"* ]]; then
        yum install -y epel-release
        yum install -y openvpn easy-rsa
    fi
}

# 配置防火墙
configure_firewall() {
    print_message "配置防火墙..."
    
    if [[ "$OS" == *"Ubuntu"* ]]; then
        ufw allow 1194/udp
        ufw allow 22/tcp
        ufw --force enable
        print_message "防火墙已启用，UDP 1194端口已开放"
    elif [[ "$OS" == *"CentOS"* ]] || [[ "$OS" == *"Rocky"* ]]; then
        systemctl start firewalld
        systemctl enable firewalld
        firewall-cmd --permanent --add-port=1194/udp
        firewall-cmd --permanent --add-port=22/tcp
        firewall-cmd --reload
        print_message "防火墙已启用，UDP 1194端口已开放"
    fi
}

# 创建证书目录
create_cert_dirs() {
    print_message "创建证书目录..."
    
    mkdir -p /etc/openvpn/easy-rsa
    mkdir -p /etc/openvpn/server
    mkdir -p /etc/openvpn/client
}

# 生成证书
generate_certificates() {
    print_message "生成证书..."
    
    cd /etc/openvpn/easy-rsa
    
    # 复制easy-rsa脚本
    if [[ "$OS" == *"Ubuntu"* ]]; then
        cp -r /usr/share/easy-rsa/* .
    elif [[ "$OS" == *"CentOS"* ]] || [[ "$OS" == *"Rocky"* ]]; then
        cp -r /usr/share/easy-rsa/* .
    fi
    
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
    
    # 初始化PKI
    ./easyrsa init-pki
    ./easyrsa build-ca nopass
    
    # 生成服务器证书
    ./easyrsa build-server-full server nopass
    
    # 生成客户端证书
    ./easyrsa build-client-full client1 nopass
    
    # 生成Diffie-Hellman参数
    ./easyrsa gen-dh
    
    # 生成TLS认证密钥
    openvpn --genkey secret ta.key
    
    # 复制证书到OpenVPN目录
    cp pki/ca.crt /etc/openvpn/server/
    cp pki/issued/server.crt /etc/openvpn/server/
    cp pki/private/server.key /etc/openvpn/server/
    cp pki/dh.pem /etc/openvpn/server/
    cp ta.key /etc/openvpn/server/
    
    # 复制客户端证书
    cp pki/issued/client1.crt /etc/openvpn/client/
    cp pki/private/client1.key /etc/openvpn/client/
    cp pki/ca.crt /etc/openvpn/client/
    cp ta.key /etc/openvpn/client/
    
    print_message "证书生成完成"
}

# 创建服务器配置文件
create_server_config() {
    print_message "创建服务器配置文件..."
    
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
cipher AES-256-CBC
auth SHA256
user nobody
group nogroup
persist-key
persist-tun
status openvpn-status.log
verb 3
explicit-exit-notify 1
EOF
}

# 启用IP转发
enable_ip_forward() {
    print_message "启用IP转发..."
    
    echo 'net.ipv4.ip_forward=1' >> /etc/sysctl.conf
    sysctl -p
}

# 创建iptables规则
create_iptables_rules() {
    print_message "创建iptables规则..."
    
    # 保存当前iptables规则
    if command -v iptables-save >/dev/null 2>&1; then
        iptables-save > /etc/iptables.rules
    fi
    
    # 创建iptables规则脚本
    cat > /etc/openvpn/iptables-rules.sh << 'EOF'
#!/bin/bash
# 清除现有规则
iptables -F
iptables -X
iptables -t nat -F
iptables -t nat -X

# 设置默认策略
iptables -P INPUT ACCEPT
iptables -P FORWARD ACCEPT
iptables -P OUTPUT ACCEPT

# 允许本地回环
iptables -A INPUT -i lo -j ACCEPT

# 允许已建立的连接
iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# 允许SSH
iptables -A INPUT -p tcp --dport 22 -j ACCEPT

# 允许OpenVPN
iptables -A INPUT -p udp --dport 1194 -j ACCEPT

# 允许ICMP
iptables -A INPUT -p icmp -j ACCEPT

# NAT规则
iptables -t nat -A POSTROUTING -s 10.8.0.0/24 -o eth0 -j MASQUERADE

# 保存规则
iptables-save > /etc/iptables.rules
EOF
    
    chmod +x /etc/openvpn/iptables-rules.sh
    /etc/openvpn/iptables-rules.sh
    
    # 创建iptables恢复脚本
    cat > /etc/network/if-up.d/iptables << 'EOF'
#!/bin/bash
iptables-restore < /etc/iptables.rules
EOF
    
    chmod +x /etc/network/if-up.d/iptables
}

# 启动OpenVPN服务
start_openvpn() {
    print_message "启动OpenVPN服务..."
    
    systemctl enable openvpn@server
    systemctl start openvpn@server
    
    # 检查服务状态
    if systemctl is-active --quiet openvpn@server; then
        print_message "OpenVPN服务启动成功"
    else
        print_error "OpenVPN服务启动失败"
        systemctl status openvpn@server
    fi
}

# 创建客户端配置文件
create_client_config() {
    print_message "创建客户端配置文件..."
    
    # 获取服务器公网IP
    SERVER_IP=$(curl -s ifconfig.me)
    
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
    
    print_message "客户端配置文件已创建: /etc/openvpn/client/client1.ovpn"
    print_message "请将此文件下载到Windows客户端使用"
}

# 显示安装完成信息
show_completion_info() {
    print_message "=========================================="
    print_message "VPN服务器安装完成！"
    print_message "=========================================="
    print_message "服务器配置信息："
    print_message "- 端口: 1194 (UDP)"
    print_message "- 协议: OpenVPN"
    print_message "- 内网段: 10.8.0.0/24"
    print_message ""
    print_message "客户端配置文件位置:"
    print_message "/etc/openvpn/client/client1.ovpn"
    print_message ""
    print_message "下载客户端配置文件到Windows电脑，然后："
    print_message "1. 安装OpenVPN客户端"
    print_message "2. 导入client1.ovpn文件"
    print_message "3. 连接VPN服务器"
    print_message ""
    print_message "服务状态检查命令:"
    print_message "systemctl status openvpn@server"
    print_message ""
    print_message "查看连接日志:"
    print_message "tail -f /var/log/openvpn/openvpn.log"
    print_message "=========================================="
}

# 主函数
main() {
    print_message "开始安装VPN服务器..."
    
    check_root
    detect_os
    update_system
    install_openvpn
    configure_firewall
    create_cert_dirs
    generate_certificates
    create_server_config
    enable_ip_forward
    create_iptables_rules
    start_openvpn
    create_client_config
    show_completion_info
}

# 运行主函数
main "$@"
