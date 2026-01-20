【 无服务器影视 App - 源码包使用与配置指南 】

1. 核心配置修改
   打开源码目录下的 `lib/config/buyer_config.dart` 文件。
   这是 App 的控制中心，您需要修改以下三项：

   - appConfigUrl: 您的 GitHub 加密配置文件地址 (config.dat 的直链)。
   - appSecretKey: 您的加密密钥 (必须与 encrypt_tool.dart 中的密钥一致)。
   - prefilledLicenseKey: (可选) 如果是给特定客户打包，可在此填入授权码，客户安装即激活。

2. 如何生成 config.dat ?
   源码根目录下有一个 `encrypt_tool.dart` 工具。
   
   修改配置：
   - 打开 encrypt_tool.dart
   - 修改 api_sources (资源站)、whitelist (授权白名单)、ads (广告) 等内容。
   
   运行工具：
   - 在终端执行: dart encrypt_tool.dart
   - 工具会生成一个 `config.dat` 文件。
   - 将此文件上传到您的 GitHub 仓库，并获取 Raw 链接填入 `buyer_config.dart`。

3. 如何打包 APK ?
   在终端运行:
   flutter clean
   flutter build apk --release

   输出文件位于: build/app/outputs/flutter-apk/app-release.apk

4. 常见问题
   Q: 为什么改了 config.dat App 没变化？
   A: GitHub Pages 有缓存，通常需要等待 1-2 分钟，建议完全关闭 App 重启。

   Q: 提示“授权无效”？
   A: 请检查 encrypt_tool.dart 里的 whitelist 是否包含您的 Key，且密钥是否一致。
