/// Persian/Arabic aware text normalisation used by the search engine
/// (spec §6.5 smart search, §10.3 typo tolerant search).
class TextNormalizer {
  TextNormalizer._();

  static const Map<String, String> _charMap = {
    'ي': 'ی',
    'ى': 'ی',
    'ئ': 'ی',
    'ك': 'ک',
    'ة': 'ه',
    'ۀ': 'ه',
    'أ': 'ا',
    'إ': 'ا',
    'آ': 'ا',
    'ٱ': 'ا',
    'ؤ': 'و',
    '۰': '0',
    '۱': '1',
    '۲': '2',
    '۳': '3',
    '۴': '4',
    '۵': '5',
    '۶': '6',
    '۷': '7',
    '۸': '8',
    '۹': '9',
    '٠': '0',
    '١': '1',
    '٢': '2',
    '٣': '3',
    '٤': '4',
    '٥': '5',
    '٦': '6',
    '٧': '7',
    '٨': '8',
    '٩': '9',
  };

  static final RegExp _diacritics = RegExp('[\u064B-\u065F\u0670\u0640]');
  static final RegExp _spaces = RegExp(r'[\s\u200c\u200d\u200e\u200f\u00a0]+');
  static final RegExp _punct = RegExp(r'''[\-_.,،;:!?؟"'()\[\]{}«»/\\|+*#%^&=<>~`]''');

  /// Lower-cases, unifies Arabic/Persian letters & digits, strips diacritics,
  /// converts ZWNJ/punctuation to spaces and collapses extra spaces.
  static String normalize(String? input) {
    if (input == null || input.isEmpty) return '';
    final sb = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      sb.write(_charMap[ch] ?? ch);
    }
    var s = sb.toString().toLowerCase();
    s = s.replaceAll(_diacritics, '');
    s = s.replaceAll(_punct, ' ');
    s = s.replaceAll(_spaces, ' ').trim();
    return s;
  }

  /// Normalised and without any spaces (helps "کوکا کولا" == "کوکاکولا").
  static String compact(String? input) => normalize(input).replaceAll(' ', '');

  /// Converts Persian/Arabic digits to latin digits only (for numeric fields).
  static String latinDigits(String input) {
    final sb = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      final m = _charMap[ch];
      if (m != null && m.length == 1 && m.codeUnitAt(0) >= 48 && m.codeUnitAt(0) <= 57) {
        sb.write(m);
      } else {
        sb.write(ch);
      }
    }
    return sb.toString();
  }

  /// Splits normalised text into tokens.
  static List<String> tokens(String? input) {
    final n = normalize(input);
    if (n.isEmpty) return const [];
    return n.split(' ').where((t) => t.isNotEmpty).toList();
  }

  /// Builds the denormalised search column stored with each product.
  static String buildSearchText({
    required String name,
    String? barcode,
    String? productCode,
    String? supplier,
  }) {
    final n = normalize(name);
    final parts = <String>[n];
    final c = n.replaceAll(' ', '');
    if (c != n) parts.add(c);
    if (barcode != null && barcode.isNotEmpty) parts.add(normalize(barcode));
    if (productCode != null && productCode.isNotEmpty) parts.add(normalize(productCode));
    if (supplier != null && supplier.isNotEmpty) parts.add(normalize(supplier));
    return parts.join(' ');
  }
}
