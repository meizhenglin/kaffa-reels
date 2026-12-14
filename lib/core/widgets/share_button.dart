import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_localizations.dart';
import '../../features/recommend/models/video_info.dart';
import '../../services/share_service.dart';

/// 通用分享参数。业务方在不能直接用 [VideoInfo] 时（如分享排行榜、福利、纯链接等）
/// 可以用这个直接传。
class ShareContent {
  const ShareContent({
    required this.title,
    this.text,
    this.url,
    this.imageUrl,
    this.contentId,
  });

  final String title;
  final String? text;
  final String? url;
  final String? imageUrl;

  /// 埋点用的内容 ID（短剧为 videoId），便于统计各内容分享效果。
  final String? contentId;

  /// 从 [VideoInfo] 构造默认分享参数。
  /// [shareUrlBuilder] 允许业务方定制短剧页 URL，默认生成可直接打开播放器并定位剧集的深链。
  factory ShareContent.fromVideo(
    VideoInfo video, {
    String Function(VideoInfo)? shareUrlBuilder,
    String? hashtag,
  }) {
    final url = (shareUrlBuilder ?? buildShareUrl)(video);
    final description = video.content.trim();
    final buffer = StringBuffer()..writeln(video.title);
    if (description.isNotEmpty) {
      buffer..writeln()..writeln(description);
    }
    buffer..writeln()..writeln(url);
    if (hashtag != null && hashtag.isNotEmpty) {
      buffer
        ..writeln()
        ..write(hashtag);
    }
    return ShareContent(
      title: video.title,
      text: buffer.toString(),
      url: url,
      imageUrl: video.coverUrl,
      contentId: video.videoId.toString(),
    );
  }

  /// H5 服务器（nginx）没有为 Flutter Web 配置 SPA 回退，/short-video 会 404，
  /// 因此分享链接走根路径 + query；App 加载后由 router_config.dart 的 redirect
  /// 在客户端内部跳转到 /short-video。
  static String buildShareUrl(VideoInfo video) {
    final initialIndex = video.serialNum > 1 ? video.serialNum - 1 : 0;
    return Uri.https(
      'h5.qahwatv.com',
      '/',
      {
        'videoId': video.videoId.toString(),
        'episodesId': video.id.toString(),
        'initialIndex': initialIndex.toString(),
      },
    ).toString();
  }
}

/// 通过官方网页链接分享（Web 端或原生 ShareSDK 失败时的兜底）。
Future<bool> _launchLinkShare(String platform, ShareContent content) async {
  final text = content.text ?? content.title;
  final link = content.url ?? '';

  Future<bool> tryLaunch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  // Facebook 不走 ShareSDK 的网页分享：那条链路依赖 FB 后台配置的
  // 「有效 OAuth 重定向 URI」，配置不匹配时 WebView 打开后会立刻把
  // fb<APP_ID> scheme 回跳到本应用，表现就是「屏幕一闪还停在 App 里」。
  // 这里改成官方 sharer 链接：装了客户端时先尝试在客户端内打开，否则交给浏览器。
  if (platform == _facebookPlatformId) {
    final sharer = Uri.https('www.facebook.com', '/sharer/sharer.php', {
      'u': link,
    });
    if (!kIsWeb) {
      final inAppShare = Uri.parse(
        'fb://facewebmodal/f?href=${Uri.encodeComponent(sharer.toString())}',
      );
      if (await tryLaunch(inAppShare)) return true;
    }
    return tryLaunch(sharer);
  }

  final uri = platform == _whatsappPlatformId
      ? Uri.https('wa.me', '', {
          'text': [text, link].where((s) => s.isNotEmpty).join('\n'),
        })
      : Uri.https('t.me', '/share/url', {'url': link, 'text': text});
  return tryLaunch(uri);
}

/// 按文件头识别封面实际格式，避免把 PNG/WebP 声明成 JPEG 导致社交 App 解码失败。
({String name, String mimeType}) _coverFileMeta(Uint8List bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF) {
    return (name: 'cover.jpg', mimeType: 'image/jpeg');
  }
  if (bytes.length >= 4 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    return (name: 'cover.png', mimeType: 'image/png');
  }
  if (bytes.length >= 12 &&
      String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
      String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
    return (name: 'cover.webp', mimeType: 'image/webp');
  }
  if (bytes.length >= 4 &&
      String.fromCharCodes(bytes.sublist(0, 4)) == 'GIF8') {
    return (name: 'cover.gif', mimeType: 'image/gif');
  }
  return (name: 'cover.jpg', mimeType: 'image/jpeg');
}

/// 用系统分享面板发送封面图 + 文案 + 链接。
/// 链接预览的 OG 图片由服务器决定，无法按剧动态设置；
/// 直接带图分享是纯客户端可行的替代方案。
Future<bool> _shareWithCover(ShareContent content) async {
  final imageUrl = content.imageUrl;
  if (imageUrl == null || imageUrl.isEmpty) return false;
  try {
    final response = await Dio().get<List<int>>(
      imageUrl,
      options: Options(responseType: ResponseType.bytes),
    );
    final data = response.data;
    if (data == null || data.isEmpty) return false;
    final bytes = Uint8List.fromList(data);
    final fileMeta = _coverFileMeta(bytes);
    final result = await Share.shareXFiles(
      [
        XFile.fromData(
          bytes,
          name: fileMeta.name,
          mimeType: fileMeta.mimeType,
        ),
      ],
      text: [content.title, content.url ?? '']
          .where((s) => s.isNotEmpty)
          .join('\n'),
    );
    return result.status == ShareResultStatus.success;
  } catch (_) {
    return false;
  }
}

/// 显示分享平台选择 sheet，命中后调用 [ShareService.share]。
/// 返回用户最终选择的平台 id，未选则返回 null。
Future<String?> showShareSheet(BuildContext context, ShareContent content) async {
  final l10n = AppLocalizations.of(context);
  void logShare(String platform, AppShareResult result) {
    try {
      unawaited(
        FirebaseAnalytics.instance
            .logEvent(
              name: 'share',
              parameters: {
                'platform': platform,
                'result': result.name,
                'content_id': content.contentId ?? '',
              },
            )
            .catchError((_) {}),
      );
    } catch (_) {
      // Web 缺少 measurementId 等环境下埋点失败不应影响分享本身。
    }
  }

  // Twitter/X、Facebook 走原生 ShareSDK，Web 上不可用；
  // WhatsApp/Telegram 走官方网页分享链接，原生与 Web 都可用。
  final options = <_ShareOption>[
    if (!kIsWeb)
      _ShareOption(
        'twitter',
        l10n.sharePlatformX,
        color: const Color(0xFF000000),
        badge: '𝕏',
      ),
    _ShareOption(
      _facebookPlatformId,
      l10n.sharePlatformFacebook,
      color: const Color(0xFF1877F2),
      badge: 'f',
    ),
    // TikTok / 分享封面 暂时隐藏：TikTok 走系统图片分享，需要用户再选一次 App，
    // 体验不如直达；封面分享与之重复。需要时把对应 _ShareOption 加回来即可。
    _ShareOption(
      _whatsappPlatformId,
      l10n.shareWhatsapp,
      color: const Color(0xFF25D366),
      badge: 'W',
    ),
    _ShareOption(
      _telegramPlatformId,
      l10n.shareTelegram,
      color: const Color(0xFF0088CC),
      badge: 'T',
    ),
    _ShareOption(_copyPlatformId, l10n.copyLink),
  ];
  final platform = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return SafeArea(
        child: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF1C1C1E),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                child: Text(
                  l10n.shareTo,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              ...options.map(
                (o) => ListTile(
                  leading: o.id == _copyPlatformId
                      ? const Icon(Icons.content_copy, color: Colors.white70)
                      : o.id == _coverSharePlatformId
                          ? const Icon(Icons.image_outlined,
                              color: Colors.white70)
                          : CircleAvatar(
                          radius: 18,
                          backgroundColor: o.color,
                          child: Text(
                            o.badge ?? '',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                  title: Text(
                    o.label,
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: () => Navigator.of(ctx).pop(o.id),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
  if (platform == null) return null;

  if (platform == _coverSharePlatformId || platform == _tiktokPlatformId) {
    final shared = await _shareWithCover(content);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(shared ? l10n.shareSuccess : l10n.shareFailed),
        ),
      );
    }
    logShare(platform, shared ? AppShareResult.success : AppShareResult.fail);
    return platform;
  }

  if (platform == _copyPlatformId) {
    await Clipboard.setData(
      ClipboardData(text: content.url ?? content.text ?? ''),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.copiedToClipboard)),
      );
    }
    logShare(platform, AppShareResult.success);
    return platform;
  }

  // Facebook / WhatsApp / Telegram 统一走官方链接，原生与 Web 行为一致，
  // 也不受 ShareSDK 渠道配置（OAuth 回调、机器人 token 等）影响。
  if (platform == _facebookPlatformId ||
      platform == _whatsappPlatformId ||
      platform == _telegramPlatformId) {
    final launched = await _launchLinkShare(platform, content);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            launched ? l10n.shareSuccess : l10n.shareFailed,
          ),
        ),
      );
    }
    logShare(platform, launched ? AppShareResult.success : AppShareResult.fail);
    return platform;
  }

  if (kIsWeb) return null;
  final result = await ShareService.share(
    platformName: platform,
    title: content.title,
    text: content.text,
    url: content.url,
    imageUrl: content.imageUrl,
  );
  if (context.mounted && result != AppShareResult.cancel) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result == AppShareResult.success
              ? l10n.shareSuccess
              : l10n.shareFailed,
        ),
      ),
    );
  }
  logShare(platform, result);
  return platform;
}

typedef ShareContentBuilder = ShareContent Function();

/// 可复用的分享组件。两类用法：
///
/// 1. 视频场景（最常用），传入 [VideoInfo]：
/// ```dart
/// ShareButton.video(
///   videoInfo: videoInfo,
///   icon: const Icon(Icons.share),
/// )
/// ```
///
/// 2. 自定义场景，传入 [ShareContent]：
/// ```dart
/// ShareButton(
///   content: ShareContent(title: '...', url: '...'),
/// )
/// ```
class ShareButton extends StatelessWidget {
  const ShareButton({
    super.key,
    this.content,
    this.icon,
    this.label,
    this.tooltip,
    this.iconColor,
    this.iconSize = 24,
    this.dense = false,
    this.onShared,
    VideoInfo? videoInfo,
    String Function(VideoInfo)? shareUrlBuilder,
    String? hashtag,
  })  : _videoInfo = videoInfo,
        _shareUrlBuilder = shareUrlBuilder,
        _hashtag = hashtag;

  /// 视频快捷构造：内部基于 [VideoInfo] 构造 [ShareContent]。
  const ShareButton.video({
    super.key,
    required VideoInfo videoInfo,
    String Function(VideoInfo)? shareUrlBuilder,
    String? hashtag,
    this.icon,
    this.label,
    this.tooltip,
    this.iconColor,
    this.iconSize = 24,
    this.dense = false,
    this.onShared,
  })  : content = null,
        _videoInfo = videoInfo,
        _shareUrlBuilder = shareUrlBuilder,
        _hashtag = hashtag;

  final ShareContent? content;
  final Icon? icon;
  final String? label;
  final String? tooltip;
  final Color? iconColor;
  final double iconSize;
  final bool dense;
  final void Function(String platform)? onShared;

  // 仅用于 [ShareButton.video] 构造时保存参数。
  final VideoInfo? _videoInfo;
  final String Function(VideoInfo)? _shareUrlBuilder;
  final String? _hashtag;

  ShareContent _resolveContent() {
    if (content != null) return content!;
    return ShareContent.fromVideo(
      _videoInfo!,
      shareUrlBuilder: _shareUrlBuilder,
      hashtag: _hashtag,
    );
  }

  @override
  Widget build(BuildContext context) {
    final resolvedIcon = icon ?? const Icon(Icons.share_outlined);
    return Builder(
      builder: (ctx) {
        Future<void> open() async {
          final platform = await showShareSheet(ctx, _resolveContent());
          if (platform != null) onShared?.call(platform);
        }

        if (label != null) {
          return TextButton.icon(
            onPressed: open,
            icon: Icon(resolvedIcon.icon, color: iconColor, size: iconSize),
            label: Text(label!),
            style: dense ? TextButton.styleFrom(padding: EdgeInsets.zero) : null,
          );
        }
        if (tooltip != null) {
          return IconButton(
            onPressed: open,
            tooltip: tooltip,
            icon: Icon(resolvedIcon.icon, color: iconColor, size: iconSize),
            visualDensity: dense ? VisualDensity.compact : null,
          );
        }
        return InkResponse(
          onTap: open,
          radius: iconSize,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Icon(resolvedIcon.icon, color: iconColor, size: iconSize),
          ),
        );
      },
    );
  }
}

class _ShareOption {
  const _ShareOption(this.id, this.label, {this.color, this.badge});
  final String id;
  final String label;
  final Color? color;
  final String? badge;
}

const String _copyPlatformId = 'copy';
const String _coverSharePlatformId = 'cover_share';
const String _facebookPlatformId = 'facebook';
const String _whatsappPlatformId = 'whatsapp';
const String _telegramPlatformId = 'telegram';
const String _tiktokPlatformId = 'tiktok';

