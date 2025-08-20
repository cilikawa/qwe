# 阿里云ECS VPN服务器完整搭建指南

## 服务器配置要求

### 推荐配置
- **实例规格**: 2核4GB内存（ecs.g6.large）
- **系统盘**: 40GB SSD云盘
- **操作系统**: Ubuntu 20.04 LTS
- **带宽**: 5Mbps以上
- **安全组**: 开放UDP 1194端口

### 为什么选择这个配置
- 2核4GB足够运行VPN服务
- Ubuntu系统对VPN软件支持更好
- SSD云盘提供更好的I/O性能

## 第一步：购买和配置阿里云ECS

### 1.1 购买ECS实例
1. 登录阿里云控制台
2. 选择ECS服务
3. 点击"创建实例"
4. 选择配置：
   - 付费方式：按量付费（测试用）或包年包月
   - 地域：选择离你最近的区域
   - 实例规格：ecs.g6.large
   - 镜像：Ubuntu 20.04 LTS
   - 系统盘：40GB SSD云盘
   - 带宽：5Mbps

### 1.2 配置安全组
1. 在安全组中开放以下端口：
   - 22 (SSH)
   - 1194 (UDP, VPN端口)
2. 设置安全组规则：
   - 授权策略：允许
   - 端口范围：22/22
   - 授权对象：0.0.0.0/0
   - 授权策略：允许
   - 端口范围：1194/1194
   - 授权对象：0.0.0.0/0

### 1.3 设置密码
1. 设置root密码或SSH密钥
2. 记录公网IP地址

## 第二步：连接服务器

### 2.1 使用SSH连接
```bash
# Windows用户可以使用PowerShell或PuTTY
ssh root@你的服务器IP
```

### 2.2 更新系统
```bash
apt update && apt upgrade -y
```

## 第三步：安装VPN服务器

### 3.1 下载安装脚本
```bash
# 创建脚本文件
nano vpn_install.sh
# 将vpn_install.sh的内容复制进去
```

### 3.2 运行安装脚本
```bash
chmod +x vpn_install.sh
./vpn_install.sh
```

### 3.3 生成客户端配置
```bash
chmod +x create_client.sh
./create_client.sh
```

## 第四步：配置Windows客户端

### 4.1 下载OpenVPN客户端
1. 访问：https://openvpn.net/community-downloads/
2. 下载Windows 64-bit版本
3. 安装客户端

### 4.2 下载配置文件
1. 从服务器下载client1.ovpn文件
2. 可以使用scp命令：
```bash
# 在Windows PowerShell中执行
scp root@你的服务器IP:/etc/openvpn/client/client1.ovpn C:\Users\你的用户名\Desktop\
```

### 4.3 导入配置文件
1. 将client1.ovpn文件复制到OpenVPN配置目录
2. 或者右键点击文件选择"Start OpenVPN on this config file"

## 第五步：连接VPN

### 5.1 建立连接
1. 在系统托盘中找到OpenVPN图标
2. 右键点击选择"Connect"
3. 等待连接成功

### 5.2 验证连接
1. 访问 https://whatismyipaddress.com/ 查看IP
2. 检查网络适配器中的TAP-Windows Adapter

## 第六步：测试和优化

### 6.1 测试连接
```bash
# 在服务器上查看连接状态
systemctl status openvpn@server
tail -f /var/log/openvpn/openvpn.log
```

### 6.2 性能优化
1. 调整服务器配置参数
2. 监控带宽使用情况
3. 根据需要调整实例规格

## 常见问题解决

### 连接失败
1. 检查安全组设置
2. 确认防火墙配置
3. 验证证书是否正确

### 速度慢
1. 检查服务器带宽
2. 优化路由配置
3. 考虑升级实例规格

### 证书错误
1. 重新生成证书
2. 检查证书有效期
3. 确认客户端配置

## 安全建议

1. 定期更新系统和软件
2. 使用强密码
3. 限制SSH访问IP
4. 监控异常连接
5. 定期备份配置

## 维护命令

```bash
# 查看服务状态
systemctl status openvpn@server

# 重启服务
systemctl restart openvpn@server

# 查看连接日志
tail -f /var/log/openvpn/openvpn.log

# 查看当前连接
cat /var/log/openvpn/openvpn-status.log

# 更新系统
apt update && apt upgrade -y
```

## 成本估算

- ECS实例：约￥50-100/月（按量付费）
- 带宽：约￥30-50/月（5Mbps）
- 总成本：约￥80-150/月

## 总结

通过以上步骤，你就可以成功搭建一个基于阿里云ECS的VPN服务器。这个方案具有以下优势：

1. **成本可控**：按需付费，成本透明
2. **性能稳定**：阿里云基础设施稳定可靠
3. **易于管理**：提供完整的控制台管理界面
4. **安全可靠**：支持安全组和防火墙配置
5. **扩展性强**：可根据需求调整配置

如果在搭建过程中遇到问题，可以参考常见问题解决部分，或者查看服务器日志进行排查。

