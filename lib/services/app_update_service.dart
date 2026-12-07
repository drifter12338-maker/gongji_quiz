import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:github_release_apk_updater/github_release_apk_updater.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../config/update_config.dart';

/// 检查到的新版本信息。
class UpdateInfo {
  const UpdateInfo({
    required this.currentVersion,
    required this.version,
    required this.releaseNotes,
    required this.apkUrl,
    required this.force,
  });

  final String currentVersion;
  final String version;
  final String releaseNotes;
  final String apkUrl;
  final bool force;
}

/// 基于 GitHub Releases 的更新服务。
///
/// 所有网络/API 异常都会被吞掉并返回 null，保证不影响正常刷题。
class AppUpdateService {
  AppUpdateService({Dio? dio}) : _dio = dio ?? _createDio() {
    _api = GithubApiService(dio: _dio);
    _downloader = ApkDownloaderService(dio: _dio);
    _updater = GithubReleaseApkUpdater();
  }

  final Dio _dio;
  late final GithubApiService _api;
  late final ApkDownloaderService _downloader;
  late final GithubReleaseApkUpdater _updater;
  final VersionComparator _comparator = VersionComparator();

  static Dio _createDio() {
    return Dio(
      BaseOptions(
        connectTimeout: UpdateConfig.timeout,
        receiveTimeout: UpdateConfig.timeout,
        sendTimeout: UpdateConfig.timeout,
        headers: <String, String>{
          'Accept': 'application/vnd.github.v3+json',
          'User-Agent': 'gongji-quiz-android',
        },
      ),
    );
  }

  /// 拉取最新 Release 并和当前安装版本比较。
  /// 没有配置仓库、没有新版本、网络失败都返回 null。
  Future<UpdateInfo?> checkForUpdate() async {
    if (!UpdateConfig.isConfigured) {
      debugPrint('更新检查跳过：UpdateConfig.owner 尚未配置');
      return null;
    }

    try {
      final supportedAbis = await _updater.getSupportedAbis();
      final release = await _api.getLatestGithubAPKRelease(
        ownerGithub: UpdateConfig.owner,
        repositoryGithub: UpdateConfig.repository,
        apkKeyName: UpdateConfig.apkKeyName,
        tokenGithub: UpdateConfig.token.isEmpty ? null : UpdateConfig.token,
        supportedAbis: supportedAbis,
      );
      if (release == null) return null;

      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;
      if (!_comparator.isNewerVersion(release.version, currentVersion)) {
        return null;
      }

      final note = release.releaseNote;
      final force = UpdateConfig.forceUpdate || _hasForceKeyword(note);
      return UpdateInfo(
        currentVersion: currentVersion,
        version: release.version,
        releaseNotes: _cleanNotes(note),
        apkUrl: release.apkUrl,
        force: force,
      );
    } catch (error, stackTrace) {
      debugPrint('更新检查失败，已静默跳过：$error');
      debugPrintStack(stackTrace: stackTrace);
      return null;
    }
  }

  /// 下载 APK，返回本地路径；失败返回 null。
  Future<String?> downloadApk(
    UpdateInfo info, {
    void Function(int received, int total)? onProgress,
  }) async {
    try {
      return await _downloader.downloadAPK(
        info.apkUrl,
        UpdateConfig.token.isEmpty ? null : UpdateConfig.token,
        onProgress,
      );
    } catch (error) {
      debugPrint('APK 下载失败：$error');
      return null;
    }
  }

  /// 调起系统安装界面。
  Future<void> installApk(String filePath) {
    return _updater.installApk(filePath);
  }

  bool _hasForceKeyword(String note) {
    final lower = note.toLowerCase();
    return UpdateConfig.forceKeywords.any(
      (keyword) => lower.contains(keyword.toLowerCase()),
    );
  }

  String _cleanNotes(String raw) {
    var text = raw;
    for (final keyword in UpdateConfig.forceKeywords) {
      text = text.replaceAll(keyword, '');
      text = text.replaceAll(keyword.toLowerCase(), '');
    }
    text = text.trim();
    return text.isEmpty ? '本次更新包含问题修复和体验优化。' : text;
  }
}
