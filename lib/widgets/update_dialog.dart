import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/app_update_service.dart';

/// 显示更新对话框。
///
/// [force] 为 true 时不可关闭：没有“稍后”，系统返回键也无效。
Future<void> showAppUpdateDialog(
  BuildContext context, {
  required UpdateInfo update,
  required AppUpdateService service,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: !update.force,
    builder: (dialogContext) => UpdateDialog(
      update: update,
      service: service,
    ),
  );
}

class UpdateDialog extends StatefulWidget {
  const UpdateDialog({
    super.key,
    required this.update,
    required this.service,
  });

  final UpdateInfo update;
  final AppUpdateService service;

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _downloading = false;
  bool _installed = false;
  double? _progress;
  String? _error;

  Future<void> _startDownload() async {
    if (_downloading) return;
    setState(() {
      _downloading = true;
      _installed = false;
      _progress = null;
      _error = null;
    });

    final path = await widget.service.downloadApk(
      widget.update,
      onProgress: (received, total) {
        if (!mounted || total <= 0) return;
        setState(() => _progress = received / total);
      },
    );

    if (!mounted) return;
    if (path == null) {
      setState(() {
        _downloading = false;
        _error = '下载失败，请检查网络后重试。';
      });
      return;
    }

    try {
      await widget.service.installApk(path);
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _installed = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _error = '安装失败。请确认已在系统设置中允许“公基刷题”安装未知应用。';
      });
    }
  }

  void _later() {
    if (_downloading) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final update = widget.update;
    final canPop = !update.force && !_downloading;

    return PopScope(
      canPop: canPop,
      child: AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        title: Row(
          children: <Widget>[
            const Icon(Icons.system_update_rounded, color: Color(0xFF4F6BFF)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                update.force ? '发现强制更新' : '发现新版本',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1B2340),
                ),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 390),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '当前版本：' + update.currentVersion,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF8A93A8),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '最新版本：' + update.version,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF4F6BFF),
                  ),
                ),
                if (update.force) ...<Widget>[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F0),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      '此版本为强制更新，更新完成后才能继续使用。',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: Color(0xFFC0392B),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                const Text(
                  '更新内容',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1B2340),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  update.releaseNotes,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.7,
                    color: Color(0xFF5D6880),
                  ),
                ),
                if (_downloading) ...<Widget>[
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: LinearProgressIndicator(
                      value: _progress,
                      minHeight: 7,
                      backgroundColor: const Color(0xFFEDF0F7),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFF4F6BFF),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _progress == null
                        ? '正在下载最新 APK…'
                        : '正在下载最新 APK… ' +
                            ((_progress! * 100).clamp(0, 100).toStringAsFixed(0)) +
                            '%',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF8A93A8),
                    ),
                  ),
                ],
                if (_installed) ...<Widget>[
                  const SizedBox(height: 14),
                  const Text(
                    '已调起系统安装界面，请按系统提示完成安装。',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: Color(0xFF2E9E7E),
                    ),
                  ),
                ],
                if (_error != null) ...<Widget>[
                  const SizedBox(height: 14),
                  Text(
                    _error!,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: Color(0xFFC0392B),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: _buildActions(update),
      ),
    );
  }

  List<Widget> _buildActions(UpdateInfo update) {
    if (_downloading) {
      return const <Widget>[
        Padding(
          padding: EdgeInsets.only(right: 8),
          child: Text(
            '下载中…',
            style: TextStyle(fontSize: 12, color: Color(0xFF8A93A8)),
          ),
        ),
      ];
    }

    if (_error != null) {
      return <Widget>[
        TextButton(
          onPressed: _startDownload,
          child: const Text('重试'),
        ),
        if (update.force)
          TextButton(
            onPressed: () => SystemNavigator.pop(),
            child: const Text('退出应用'),
          )
        else
          TextButton(
            onPressed: _later,
            child: const Text('稍后'),
          ),
      ];
    }

    if (_installed) {
      return <Widget>[
        TextButton(
          onPressed: update.force ? () => SystemNavigator.pop() : _later,
          child: Text(update.force ? '退出应用' : '关闭'),
        ),
      ];
    }

    return <Widget>[
      if (!update.force)
        TextButton(
          onPressed: _later,
          child: const Text('稍后'),
        ),
      FilledButton(
        onPressed: _startDownload,
        child: const Text('立即更新'),
      ),
    ];
  }
}
