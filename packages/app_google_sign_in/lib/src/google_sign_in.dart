import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in_android/google_sign_in_android.dart';
import 'package:google_sign_in_ios/google_sign_in_ios.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

export 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart'
    show SignInOption;

class AppGoogleSignInPlugin {
  /// Web 平台的 generated_plugin_registrant 会以
  /// `registerWith(registrar)` 调用（传入 flutter_web_plugins 的 Registrar），
  /// 而 Android/iOS 的 dartPluginClass 注册是无参调用。
  /// 用可选参数兼容两种方式（注册逻辑本身不需要 registrar）。
  static void registerWith([Object? registrar]) {
    // 【必须最先判断】Web 上 defaultTargetPlatform 会按浏览器 UA 返回
    // android/iOS，不先拦住会误注册移动端实现（MethodChannel 在 web 上
    // 是 no-op，signIn 会永远挂起）。
    // Web 的 Google 登录改由 firebase_auth 的 signInWithPopup 完成
    // （见 AuthRepository._signInWithGoogleOnWeb），这里不注册任何实现，
    // 也就不会加载 GIS 的 gsi/client 脚本。
    if (kIsWeb) {
      return;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      GoogleSignInPlatform.instance = GoogleSignInAndroid();
      return;
    }

    if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      GoogleSignInPlatform.instance = GoogleSignInIOS();
    }
  }
}

class GoogleSignInAuthentication {
  GoogleSignInAuthentication._(this._data);

  final GoogleSignInTokenData _data;

  String? get idToken => _data.idToken;
  String? get accessToken => _data.accessToken;
  String? get serverAuthCode => _data.serverAuthCode;
}

@immutable
class GoogleSignInAccount {
  GoogleSignInAccount._(this._googleSignIn, GoogleSignInUserData data)
      : displayName = data.displayName,
        email = data.email,
        id = data.id,
        photoUrl = data.photoUrl,
        serverAuthCode = data.serverAuthCode,
        _idToken = data.idToken;

  final String? displayName;
  final String email;
  final String id;
  final String? photoUrl;
  final String? serverAuthCode;
  final String? _idToken;
  final GoogleSignIn _googleSignIn;

  Future<GoogleSignInAuthentication> get authentication async {
    if (_googleSignIn.currentUser != this) {
      throw StateError('User is no longer signed in.');
    }

    final response = await GoogleSignInPlatform.instance.getTokens(
      email: email,
      shouldRecoverAuth: true,
    );

    response.idToken ??= _idToken;
    return GoogleSignInAuthentication._(response);
  }
}

class GoogleSignIn {
  GoogleSignIn({
    this.signInOption = SignInOption.standard,
    this.scopes = const <String>[],
    this.hostedDomain,
    this.clientId,
    this.serverClientId,
    this.forceCodeForRefreshToken = false,
    this.forceAccountName,
  });

  final SignInOption signInOption;
  final List<String> scopes;
  final String? hostedDomain;
  final String? clientId;
  final String? serverClientId;
  final bool forceCodeForRefreshToken;
  final String? forceAccountName;

  GoogleSignInAccount? _currentUser;
  Future<void>? _initialization;

  GoogleSignInAccount? get currentUser => _currentUser;

  Future<void> _ensureInitialized() {
    return _initialization ??= GoogleSignInPlatform.instance.initWithParams(
      SignInInitParameters(
        signInOption: signInOption,
        scopes: scopes,
        hostedDomain: hostedDomain,
        clientId: clientId,
        serverClientId: serverClientId,
        forceCodeForRefreshToken: forceCodeForRefreshToken,
        forceAccountName: forceAccountName,
      ),
    );
  }

  Future<GoogleSignInAccount?> signIn() async {
    await _ensureInitialized();
    final data = await GoogleSignInPlatform.instance.signIn();
    if (data == null) {
      _currentUser = null;
      return null;
    }
    final account = GoogleSignInAccount._(this, data);
    _currentUser = account;
    return account;
  }

  Future<void> signOut() async {
    await _ensureInitialized();
    _currentUser = null;
    await GoogleSignInPlatform.instance.signOut();
  }

  Future<void> disconnect() async {
    await _ensureInitialized();
    _currentUser = null;
    await GoogleSignInPlatform.instance.disconnect();
  }
}
