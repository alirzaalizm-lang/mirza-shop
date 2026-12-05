import 'package:flutter_test/flutter_test.dart';
import 'package:mirza_shop/core/utils/formatters.dart';
import 'package:mirza_shop/core/utils/fuzzy.dart';
import 'package:mirza_shop/core/utils/jalali.dart';
import 'package:mirza_shop/core/utils/text_normalizer.dart';
import 'package:mirza_shop/core/l10n/lang.dart';

void main() {
  group('TextNormalizer', () {
    test('unifies Arabic and Persian letters', () {
      expect(TextNormalizer.normalize('كيك'), TextNormalizer.normalize('کیک'));
      expect(TextNormalizer.normalize('ي'), 'ی');
      expect(TextNormalizer.normalize('ك'), 'ک');
    });
    test('unifies digits', () {
      expect(TextNormalizer.latinDigits('۱۲۳٤٥'), '12345');
      expect(TextNormalizer.normalize('شیر ۲ لیتری'), 'شیر 2 لیتری');
    });
    test('removes zwnj / diacritics / punctuation and lowercases', () {
      expect(TextNormalizer.normalize('می‌خواهم'), TextNormalizer.normalize('می خواهم'));
      expect(TextNormalizer.normalize('Coca-Cola!'), 'coca cola');
      expect(TextNormalizer.normalize('  کوکا   کولا '), 'کوکا کولا');
    });
    test('compact strips spaces', () {
      expect(TextNormalizer.compact('کوکا کولا'), 'کوکاکولا');
    });
  });

  group('Fuzzy', () {
    test('levenshtein', () {
      expect(Fuzzy.levenshtein('kitten', 'sitting'), 3);
      expect(Fuzzy.levenshtein('', 'abc'), 3);
      expect(Fuzzy.levenshtein('abc', 'abc'), 0);
    });
    test('typo tolerant matches (spec §10.3)', () {
      // «کوکاکلا» should find «کوکاکولا»
      expect(Fuzzy.score('کوکاکلا', 'کوکاکولا'), greaterThanOrEqualTo(Fuzzy.threshold));
      expect(Fuzzy.score('بیسکوت', 'بیسکویت ساقه طلایی'), greaterThanOrEqualTo(Fuzzy.threshold));
      expect(Fuzzy.score('pepsy', 'Pepsi 1.5L'), greaterThanOrEqualTo(Fuzzy.threshold));
    });
    test('unrelated words do not match', () {
      expect(Fuzzy.score('برنج', 'شامپو'), lessThan(Fuzzy.threshold));
    });
  });

  group('JalaliDate', () {
    test('known conversions', () {
      expect(JalaliDate.fromDateTime(DateTime(2026, 3, 21)).format(), '1405/01/01');
      expect(JalaliDate.fromDateTime(DateTime(2026, 12, 5)).format(), '1405/09/14');
      expect(JalaliDate.fromDateTime(DateTime(2025, 3, 20)).format(), '1403/12/30');
      expect(JalaliDate.fromDateTime(DateTime(2024, 3, 20)).format(), '1403/01/01');
    });
  });

  group('Fmt', () {
    test('group and parse prices', () {
      AppLang.code = 'en';
      AppLang.persianDigits = false;
      expect(Fmt.groupInt(1250000), '1,250,000');
      expect(Fmt.parsePrice('۱٬۲۵۰٬۰۰۰'), 1250000);
      expect(Fmt.parsePrice('1,250'), 1250);
      expect(Fmt.parsePrice('abc'), isNull);
      expect(Fmt.parseQty('2.5'), 2.5);
    });
    test('persian digits in fa', () {
      AppLang.code = 'fa';
      AppLang.persianDigits = true;
      expect(Fmt.digits('123'), '۱۲۳');
      AppLang.code = 'en';
      AppLang.persianDigits = false;
      expect(Fmt.digits('123'), '123');
    });
  });
}
