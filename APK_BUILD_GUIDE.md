# 📦 安卓 APK 打包保姆级教程

这份教程将教你如何把代码变成可以安装到手机上的 `.apk` 文件。

---

## 🚀 方法一：快速打包（测试/自用）
**适用场景**：自己安装测试、发给朋友体验。
**特点**：无需复杂配置，**但以后无法覆盖安装（签名不一致）**，且部分手机由于是调试签名可能会报毒。

### 第 1 步：运行打包命令
打开终端（Terminal），在项目根目录下输入：
```bash
flutter build apk --release
```
*(注意：第一次打包可能需要几分钟下载 gradle 依赖，请耐心等待)*

### 第 2 步：找到 APK
打包成功后，终端会提示 `Built build/app/outputs/flutter-apk/app-release.apk`。
你可以通过文件管理器找到它：
**路径**：`项目文件夹 -> build -> app -> outputs -> flutter-apk -> app-release.apk`

可以把它重命名为 `影视App_v1.0.apk` 发送给手机安装！

---

## 🛡️ 方法二：正式打包（推荐/长期运营）
**适用场景**：正式发布、长期运营。
**特点**：拥有唯一的“身份证”（签名），以后更新 App 可以直接覆盖安装，不会丢失用户数据。

### 第 1 步：生成签名密钥 (Keystore)
在终端运行以下命令（直接复制）：
```bash
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```
*   系统会提示你输入密码（看不见的，输入完回车）。**请务必记住这个密码！即将在第 2 步用到**。
*   后续的“您的名字与姓氏是什么？”等问题，可以直接回车跳过，最后输入 `yes` 确认。

生成的 `upload-keystore.jks` 文件会出现在你的项目根目录下。**请把这个文件移到 `android/app/` 文件夹内。**

### 第 2 步：配置密钥信息
在 `android/` 目录下新建一个文件 `key.properties`，填入刚才设置的密码：
```properties
storePassword=你的密码
keyPassword=你的密码
keyAlias=upload
storeFile=upload-keystore.jks
```

### 第 3 步：修改构建配置
打开 `android/app/build.gradle.kts` 文件。
我们需要告诉安卓使用刚才的密钥。

**找到 `android { ... }` 这一块，添加 `signingConfigs`：**

```kotlin
android {
    // ... 其他代码不变

    // 1. 添加这一段 (签名配置)
    signingConfigs {
        create("release") {
            val keystorePropertiesFile = rootProject.file("key.properties")
            val keystoreProperties = java.util.Properties()
            if (keystorePropertiesFile.exists()) {
                keystoreProperties.load(java.io.FileInputStream(keystorePropertiesFile))
            }
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }

    buildTypes {
        release {
            // 2. 修改这里，使用刚才创建的 release 签名
            // 原来是: signingConfig = signingConfigs.getByName("debug")
            // 修改为:
            signingConfig = signingConfigs.getByName("release")
            
            // 可选：开启代码混淆 (shrinkResources 需要配合 minifyEnabled)
            // isMinifyEnabled = true
            // isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}
```

### 第 4 步：正式打包
现在再次运行：
```bash
flutter build apk --release
```

这次生成的 `app-release.apk` 就是带正式签名的安装包了！🎉

---

## ❓ 常见问题

**Q: 打包失败，提示 `java` 报错？**
A: 确保你的电脑安装了 Java 环境。如果没有，可以尝试用 Android Studio 打开 `android` 目录，它会自动配置环境。

**Q: 安装时手机提示“风险应用”？**
A: 因为没有上架应用商店（如小米、华为商店），手机会默认警报。属于正常现象，点击“继续安装”或“授权安装”即可。

**Q: 如何修改 App 名字和图标？**
*   **名字**: 修改 `android/app/src/main/AndroidManifest.xml` 中的 `android:label="你的APP名"`。
*   **图标**: 推荐使用 `flutter_launcher_icons` 插件自动生成，或者手动替换 `android/app/src/main/res/mipmap-*` 下的图片。
