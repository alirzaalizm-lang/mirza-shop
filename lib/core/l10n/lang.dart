import 'package:flutter/widgets.dart';

/// Lightweight bilingual helper (Persian default, English) – spec §12.11, Pro §8.
///
/// Widgets call `context.tr('فارسی', 'English')`, which also registers a
/// dependency on [Localizations] so the text rebuilds when the language
/// changes. Non-widget code uses [trg].
class AppLang {
  AppLang._();
  static String code = 'fa';
  static bool get isFa => code == 'fa';
  static bool persianDigits = true;
}

String trg(String fa, String en) => AppLang.isFa ? fa : en;

extension TrContext on BuildContext {
  String tr(String fa, String en) {
    final locale = Localizations.maybeLocaleOf(this);
    final isFa = (locale?.languageCode ?? AppLang.code) == 'fa';
    return isFa ? fa : en;
  }

  bool get isFa => (Localizations.maybeLocaleOf(this)?.languageCode ?? AppLang.code) == 'fa';
}
