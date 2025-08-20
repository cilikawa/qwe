# Windows VPN客户端安装指南

## 1. 下载OpenVPN客户端

访问官方网站下载Windows版本：
https://openvpn.net/community-downloads/

选择 "Windows 64-bit" 版本下载并安装。

## 2. 导入配置文件

1. 将服务器上的 `client1.ovpn` 文件下载到Windows电脑
2. 右键点击 `client1.ovpn` 文件
3. 选择 "Start OpenVPN on this config file"
4. 或者将文件复制到 `C:\Program Files\OpenVPN\config\` 目录

## 3. 连接VPN

1. 在系统托盘中找到OpenVPN图标
2. 右键点击图标
3. 选择 "Connect"
4. 输入用户名密码（如果有的话）
5. 等待连接成功

## 4. 验证连接

连接成功后，你的网络流量将通过VPN服务器路由。
可以通过以下方式验证：
- 访问 https://whatismyipaddress.com/ 查看IP地址
- 检查网络适配器中是否出现 "TAP-Windows Adapter V9"

## 5. 断开连接

右键点击系统托盘中的OpenVPN图标，选择 "Disconnect" 即可断开VPN连接。

## 注意事项

- 首次连接时，Windows可能会弹出防火墙提示，请选择"允许"
- 如果连接失败，请检查服务器IP地址和端口是否正确
- 确保服务器防火墙已开放UDP 1194端口

