# 应用内更新（GitHub Releases）

本项目使用 [github_release_apk_updater](https://pub.dev/packages/github_release_apk_updater) 的 GitHub Releases 方案：App 启动时请求 GitHub 最新 Release，比较版本，下载 APK 并调起系统安装器。不需要自建后端。

## 1. 当前实现位置

| 文件 | 作用 |
|---|---|
| `lib/config/update_config.dart` | 仓库地址、APK 关键字、Token、强制更新开关、超时 |
| `lib/services/app_update_service.dart` | 拉取 Release、版本比较、下载 APK、调用安装 |
| `lib/widgets/update_dialog.dart` | 可选/强制更新对话框、下载进度、错误重试 |
| `lib/screens/home_screen.dart` | 首页第一帧后触发检查；失败静默 |
| `third_party/github_release_apk_updater/` | 兼容当前 Flutter 3.24.5 的插件源码副本 |

### 为什么有 third_party

pub.dev 上 1.0.0～1.0.11 要求 Dart 3.11.3 以上，1.0.12 要求 Dart 3.13.3；当前项目是 Flutter 3.24.5 / Dart 3.5.4，无法直接解析官方包。

所以把官方 1.0.12 的 Dart/Android 源码复制到 `third_party/`，只调整了：

- Dart SDK 约束到 `>=3.5.0`；
- 依赖版本改为兼容 Dart 3.5 的版本；
- Android 插件 Gradle 改为 AGP 8.5.2 / Kotlin 1.9.24 / compileSdk 34；
- 删除插件自己的 FileProvider，改由 App 的 AndroidManifest 统一声明，避免 authority 重复。

API 和官方插件保持一致。以后升级到 Dart 3.13+ 的 Flutter 后，可以改回官方依赖：

```yaml
dependencies:
  github_release_apk_updater: ^1.0.12
```

## 2. pubspec.yaml 依赖

当前实际配置：

```yaml
dependencies:
  flutter:
    sdk: flutter
  shared_preferences: ^2.3.2
  cupertino_icons: ^1.0.8
  github_release_apk_updater:
    path: third_party/github_release_apk_updater
  dio: ^5.11.1
  package_info_plus: ^8.3.1
  path_provider: ^2.1.5
```

## 3. 配置仓库

编辑 `lib/config/update_config.dart`：

```dart
static const String owner = String.fromEnvironment(
  'GITHUB_OWNER',
  defaultValue: 'YOUR_GITHUB_NAME', // 改成你的 GitHub 用户名/组织名
);

static const String repository = String.fromEnvironment(
  'GITHUB_REPOSITORY',
  defaultValue: 'gongji_quiz', // 改成你的仓库名
);

static const String apkKeyName = String.fromEnvironment(
  'GITHUB_APK_KEY',
  defaultValue: 'gongji_quiz',
);
```

也可以不改代码，用 dart-define 编译：

```cmd
cd /d D:\android\projects\gongji_quiz
D:\Android\flutter\bin\flutter.bat build apk --release ^
  --dart-define=GITHUB_OWNER=your-name ^
  --dart-define=GITHUB_REPOSITORY=gongji_quiz
```

> **当前构建的 v1.4.0 默认 owner 是 `YOUR_GITHUB_NAME`，所以不会发起更新检查。**  
> 必须先把 owner/repository 改成你的仓库，或使用下面的 dart-define，重新构建后才会生效。

公开仓库不需要 Token；私有仓库才需要：

```cmd
--dart-define=GITHUB_TOKEN=github_pat_xxx
```

不要把 Token 提交到 Git。

## 4. 版本比较

- 当前版本：`package_info_plus` 读取安装包的 `versionName`；
- 远端版本：Release 的 `tag_name`，例如 `v1.4.0`，插件会去掉前缀 `v`；
- 比较：`VersionComparator.isNewerVersion(远端, 当前)`；
- 只有远端严格大于当前版本才提示。

所以发版时一定要提高 `pubspec.yaml` 的 `version`：

```yaml
version: 1.4.1+9
```

前面的 `1.4.0` 是 versionName，后面的 `8` 是 versionCode。

## 5. 强制更新

两种方式任选：

1. 全局开关：`UpdateConfig.forceUpdate = true`，或编译时：
   ```cmd
   --dart-define=FORCE_UPDATE=true
   ```
2. Release 说明里加入关键词：`[force]` 或 `强制更新`。

强制更新时：

- 对话框不可点击外部关闭；
- 没有“稍后”；
- 系统返回键无效；
- 下载失败只能“重试”或“退出应用”。

普通更新有“稍后”，可以关闭。

## 6. AndroidManifest 权限与 FileProvider

App 的 `android/app/src/main/AndroidManifest.xml` 已加入：

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES" />

<application ...>
    <provider
        android:name="androidx.core.content.FileProvider"
        android:authorities="${applicationId}.github_release_apk_updater.fileprovider"
        android:exported="false"
        android:grantUriPermissions="true">
        <meta-data
            android:name="android.support.FILE_PROVIDER_PATHS"
            android:resource="@xml/provider_paths" />
    </provider>
</application>
```

`android/app/src/main/res/xml/provider_paths.xml`：

```xml
<?xml version="1.0" encoding="utf-8"?>
<paths xmlns:android="http://schemas.android.com/apk/res/android">
    <external-path name="external_files" path="." />
    <external-files-path name="external_files_path" path="." />
    <files-path name="internal_files" path="." />
    <cache-path name="cache_files" path="." />
</paths>
```

插件安装时使用同一个 authority，所以不需要再加第二个 FileProvider。

Android 8.0+ 安装 APK 需要用户允许“安装未知应用”。如果系统拦截，按提示进入设置，允许“公基刷题”安装应用。

## 7. 发布 GitHub Release

### 7.1 准备版本

1. 修改 `pubspec.yaml`：

```yaml
version: 1.4.1+9
```

2. 修改 `lib/config/update_config.dart` 的 owner/repository（或使用 dart-define）。

3. 构建：

```cmd
cd /d D:\android\projects\gongji_quiz
D:\Android\flutter\bin\flutter.bat build apk --release
```

4. 把 APK 复制到 release 目录并改名：

```text
release\gongji_quiz_v1.4.1.apk
```

### 7.2 创建 Tag

```cmd
git tag v1.4.1
git push origin v1.4.1
```

### 7.3 创建 Release

1. 打开 GitHub 仓库 → **Releases** → **Draft a new release**；
2. Tag 选择 `v1.4.1`；
3. Release title 写 `v1.4.1`；
4. 说明里写更新内容；需要强制更新就加 `[force]`；
5. 在附件区域上传 `gongji_quiz_v1.4.1.apk`；
6. 勾选 **Publish release**。

注意：

- 必须是 **Latest release**，不要留成 Draft；
- 不要勾选 Pre-release，否则 `/releases/latest` 不会返回它；
- APK 文件名建议包含 `gongji_quiz`，与 `apkKeyName` 一致；
- 公开仓库才能不带 Token 直接下载；
- 上传的是 **已签名的 release APK**，不是 debug APK。

## 8. 测试更新

1. 手机安装当前版本 1.4.0；
2. GitHub 发布更高版本 1.4.1；
3. 杀掉 App 重新打开；
4. 首页第一帧后检查，出现“发现新版本”；
5. 点“立即更新” → 下载 → 系统安装器；
6. 覆盖安装后版本变为 1.4.1。

如果 GitHub 不可达、仓库 404、API 限流、没有 Release，服务会返回 null，App 静默进入首页，不影响刷题。

## 9. 常见问题

| 问题 | 原因 | 处理 |
|---|---|---|
| 不弹更新 | owner 还是 `YOUR_GITHUB_NAME` | 改配置或用 dart-define 重新编译 |
| 不弹更新 | Release 不是 Latest / 是 Draft / Pre-release | 发布为 Latest |
| 不弹更新 | tag 版本不高于当前 versionName | 提高 pubspec version 并重新构建 |
| 下载 404 | 附件名不含 apkKeyName，或仓库私有但没有 Token | 改名/配置 Token |
| 安装被拦截 | 未允许安装未知应用 | 系统设置中允许本应用安装 |
| FileProvider 报错 | authority 不一致 | 保持 `${applicationId}.github_release_apk_updater.fileprovider` |
| API 限流 | 未登录 GitHub API 60 次/小时 | 降低检查频率或配置 Token |
