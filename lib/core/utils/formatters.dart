import 'package:flutter/services.dart';

import '../l10n/lang.dart';
import 'jalali.dart';
import 'text_normalizer.dart';

/// Number / price / date formatting helpers.
class Fmt {
  Fmt._();

  static String currencyLabel = 'تومان';

  static const _fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

  static String digits(String s) {
    if (!(AppLang.isFa && AppLang.persianDigits)) return s;
    final sb = StringBuffer();
    for (final c in s.codeUnits) {
      if (c >= 48 && c <= 57) {
        sb.write(_fa[c - 48]);
      } else {
        sb.write(String.fromCharCode(c));
      }
    }
    return sb.toString();
  }

  /// 1250000 -> "1,250,000"
  static String groupInt(num value) {
    final negative = value < 0;
    final str = value.abs().round().toString();
    final sb = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) sb.write(',');
      sb.write(str[i]);
    }
    return (negative ? '-' : '') + sb.toString();
  }

  static String toLatinDigits(String s) => TextNormalizer.latinDigits(s);

  static String number(num value) => digits(groupInt(value));

  static String price(num value, {bool withCurrency = true}) {
    final s = digits(groupInt(value));
    return withCurrency ? '$s ${currencyLabel.isEmpty ? '' : currencyLabel}'.trim() : s;
  }

  static String qty(double v) {
    final s = v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);
    return digits(s);
  }

  static String date(DateTime dt, {bool withTime = false}) {
    final time = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    String d;
    if (AppLang.isFa) {
      d = JalaliDate.fromDateTime(dt).format();
    } else {
      d = '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    }
    return digits(withTime ? '$d  $time' : d);
  }

  static String fileSize(int bytes) {
    if (bytes < 1024) return digits('$bytes B');
    if (bytes < 1024 * 1024) return digits('${(bytes / 1024).toStringAsFixed(1)} KB');
    if (bytes < 1024 * 1024 * 1024) return digits('${(bytes / 1024 / 1024).toStringAsFixed(1)} MB');
    return digits('${(bytes / 1024 / 1024 / 1024).toStringAsFixed(2)} GB');
  }

  /// Parses user input like "۱۲,۵۰۰" into 12500. Returns null when invalid.
  static int? parsePrice(String input) {
    final s = TextNormalizer.latinDigits(input).replaceAll(RegExp(r'[,\s٬،]'), '');
    if (s.isEmpty) return null;
    if (!RegExp(r'^\d{1,15}$').hasMatch(s)) return null;
    return int.tryParse(s);
  }

  static double? parseQty(String input) {
    final s = TextNormalizer.latinDigits(input).replaceAll(',', '.').replaceAll('٫', '.').trim();
    if (s.isEmpty) return null;
    return double.tryParse(s);
  }
}

/// Live thousands separator for price fields (accepts Persian digits).
class ThousandsInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final raw = TextNormalizer.latinDigits(newValue.text).replaceAll(RegExp(r'[^0-9]'), '');
    if (raw.isEmpty) return const TextEditingValue(text: '');
    final trimmed = raw.length > 15 ? raw.substring(0, 15) : raw;
    final formatted = Fmt.groupInt(int.parse(trimmed));
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
