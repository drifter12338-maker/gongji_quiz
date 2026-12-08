/// 应用内更新配置。
///
/// 默认使用 GitHub Releases；仓库地址、APK 关键字、强制更新开关都在这里改。
/// 也可以通过 --dart-define 覆盖：
///   --dart-define=GITHUB_OWNER=your-name
///   --dart-define=GITHUB_REPOSITORY=gongji_quiz
///   --dart-define=FORCE_UPDATE=true
class UpdateConfig {
  const UpdateConfig._();

  /// GitHub 用户名或组织名，例如 "zhangsan"。
  static const String owner = String.fromEnvironment(
    'GITHUB_OWNER',
    defaultValue: 'drifter12338-maker',                   //把这个地方改为自己git的位置，就能实现应用更新
  );

  /// GitHub 仓库名，例如 "gongji_quiz"。
  static const String repository = String.fromEnvironment(
    'GITHUB_REPOSITORY',
    defaultValue: 'gongji_quiz',
  );

  /// Release 中 APK 附件文件名需要包含的关键字。
  /// 建议附件名：gongji_quiz_v1.4.0.apk
  static const String apkKeyName = String.fromEnvironment(
    'GITHUB_APK_KEY',
    defaultValue: 'gongji_quiz',
  );

  /// 私有仓库才需要；公开仓库保持空字符串即可。
  static const String token = String.fromEnvironment(
    'GITHUB_TOKEN',
    defaultValue: '',
  );

  /// 全局强制更新开关。
  /// 也可以在 Release 说明里写 [force] 或 强制更新 来单独标记某个版本。
  static const bool forceUpdate = bool.fromEnvironment(
    'FORCE_UPDATE',
    defaultValue: false,
  );

  static const List<String> forceKeywords = <String>['[force]', '强制更新'];

  /// 检查更新和下载的网络超时。
  static const Duration timeout = Duration(seconds: 8);

  static bool get isConfigured {
    final value = owner.trim();
    return value.isNotEmpty && value != 'YOUR_GITHUB_NAME';
  }
}
