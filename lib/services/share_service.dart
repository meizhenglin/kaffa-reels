import 'dart:async';

import 'package:sharesdk_plugin/sharesdk_plugin.dart';

import '../core/config/build_flavor.dart';

enum AppShareResult { success, cancel, fail }

class ShareService {
  static bool _initialized = false;

  static void init() {
    if (_initialized) return;
    _initialized = true;

    try {
      final register = ShareSDKRegister();
      register.setupFacebook(
        '1153560107115108',
        'df2865bc78128762e7ed0e65ab08d179',
        // 分享面板里显示的应用名跟着渠道走，别再写死。
        BuildFlavor.brandName,
      );
      register.setupTwitter(
        'ZUV2bEZaNWtVYmFPUTljeDZhUzc6MTpjaQ',
        'TcZfOscMGrfbvMwt84ceA7goYGYtZ173mKFHlumgxkc0ymOu3z',
        'https://qahwatv.com/twitter/callback',
      );
      SharesdkPlugin.regist(register);
    } catch (e) {
      print('[ShareService] init failed: $e');
    }
  }

  static Future<AppShareResult> share({
    required String platformName,
    required String title,
    String? text,
    String? url,
    String? imageUrl,
  }) async {
    final completer = Completer<AppShareResult>();
    try {
      final platform = _getPlatform(platformName);
      if (platform == null) {
        print('[ShareService] unknown platform: $platformName');
        return AppShareResult.fail;
      }

      final params = SSDKMap();
      params.setGeneral(
        title,
        text ?? '',
        imageUrl == null ? null : [imageUrl],
        imageUrl ?? '',
        '',
        url ?? '',
        '',
        '',
        '',
        '',
        SSDKContentTypes.auto,
      );

      await SharesdkPlugin.share(platform, params, (
        state,
        userData,
        contentEntity,
        error,
      ) {
        print(
          '[ShareService] share $platformName state=$state err=${error.code}',
        );
        if (completer.isCompleted) return;
        switch (state) {
          case SSDKResponseState.Success:
            completer.complete(AppShareResult.success);
            break;
          case SSDKResponseState.Cancel:
            completer.complete(AppShareResult.cancel);
            break;
          default:
            completer.complete(AppShareResult.fail);
        }
      });
    } catch (e) {
      print('[ShareService] share failed: $e');
      if (!completer.isCompleted) completer.complete(AppShareResult.fail);
    }
    return completer.future;
  }

  static ShareSDKPlatform? _getPlatform(String name) {
    switch (name.toLowerCase()) {
      case 'facebook':
        return ShareSDKPlatforms.facebook;
      case 'twitter':
        return ShareSDKPlatforms.twitter;
      case 'sina':
      case 'weibo':
        return ShareSDKPlatforms.sina;
      case 'instagram':
        return ShareSDKPlatforms.instagram;
      case 'whatsapp':
        return ShareSDKPlatforms.whatsApp;
      case 'linkedin':
        return ShareSDKPlatforms.linkedIn;
      case 'telegram':
        return ShareSDKPlatforms.telegram;
      case 'line':
        return ShareSDKPlatforms.line;
      case 'kakaotalk':
        return ShareSDKPlatforms.kakaoTalk;
      default:
        return null;
    }
  }
}
