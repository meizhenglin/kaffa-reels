import 'package:flutter/widgets.dart';

import 'app_localizations.dart';
import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

/// 供无 BuildContext 的数据层（Provider / Service）按当前语言取文案。
/// UI 层仍应使用 AppLocalizations.of(context)。
AppLocalizations l10nForLocale(Locale locale) {
  return locale.languageCode.toLowerCase() == 'ar'
      ? AppLocalizationsAr()
      : AppLocalizationsEn();
}
