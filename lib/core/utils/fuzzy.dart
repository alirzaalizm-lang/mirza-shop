import 'dart:math' as math;

import 'text_normalizer.dart';

/// Typo tolerant matching (spec §10.3).
///
/// Uses a *semi-global* edit distance: the distance between the query and the
/// best matching substring of the candidate. This lets "نوشب کوکا" match
/// "نوشابه کوکاکولا" and "کوکا کلا" match "کوکاکولا".
class Fuzzy {
  Fuzzy._();

  /// Minimum edit distance between [pattern] and any substring of [text].
  static int semiGlobalDistance(String pattern, String text) {
    final p = pattern.runes.toList();
    final t = text.runes.toList();
    if (p.isEmpty) return 0;
    if (t.isEmpty) return p.length;
    var prev = List<int>.filled(t.length + 1, 0); // free start in text
    var cur = List<int>.filled(t.length + 1, 0);
    for (var i = 1; i <= p.length; i++) {
      cur[0] = i;
      final pc = p[i - 1];
      for (var j = 1; j <= t.length; j++) {
        final cost = pc == t[j - 1] ? 0 : 1;
        var v = prev[j - 1] + cost;
        final del = prev[j] + 1;
        if (del < v) v = del;
        final ins = cur[j - 1] + 1;
        if (ins < v) v = ins;
        cur[j] = v;
      }
      final tmp = prev;
      prev = cur;
      cur = tmp;
    }
    var best = prev[0];
    for (var j = 1; j <= t.length; j++) {
      if (prev[j] < best) best = prev[j];
    }
    return best;
  }

  /// Classic Levenshtein distance.
  static int levenshtein(String a, String b) {
    final s = a.runes.toList();
    final t = b.runes.toList();
    if (s.isEmpty) return t.length;
    if (t.isEmpty) return s.length;
    var prev = List<int>.generate(t.length + 1, (i) => i);
    var cur = List<int>.filled(t.length + 1, 0);
    for (var i = 1; i <= s.length; i++) {
      cur[0] = i;
      for (var j = 1; j <= t.length; j++) {
        final cost = s[i - 1] == t[j - 1] ? 0 : 1;
        cur[j] = math.min(math.min(cur[j - 1] + 1, prev[j] + 1), prev[j - 1] + cost);
      }
      final tmp = prev;
      prev = cur;
      cur = tmp;
    }
    return prev[t.length];
  }

  static double _sim(String q, String target) {
    final len = q.runes.length;
    if (len == 0) return 0;
    final d = semiGlobalDistance(q, target);
    return 1 - d / len;
  }

  /// Similarity score in [0, 1] between a user query and a product name.
  /// Both values may be raw (they are normalised here).
  static double score(String query, String candidate) {
    final q = TextNormalizer.normalize(query);
    final c = TextNormalizer.normalize(candidate);
    return scoreNormalized(q, c);
  }

  /// Same as [score] but expects already-normalised input (fast path).
  static double scoreNormalized(String q, String c) {
    if (q.isEmpty || c.isEmpty) return 0;
    if (c.contains(q)) return 1;
    final qc = q.replaceAll(' ', '');
    final cc = c.replaceAll(' ', '');
    if (cc.contains(qc)) return 0.98;

    // Whole query (spaces removed) aligned against the whole compact name.
    final compactScore = qc.runes.length >= 3 ? _sim(qc, cc) : 0.0;

    // Token by token: every query token must find a good partner.
    final qt = q.split(' ').where((e) => e.isNotEmpty).toList();
    var tokenTotal = 0.0;
    for (final t in qt) {
      if (t.runes.length <= 2) {
        tokenTotal += c.contains(t) ? 1 : 0;
      } else {
        tokenTotal += _sim(t, cc);
      }
    }
    final tokenScore = qt.isEmpty ? 0.0 : tokenTotal / qt.length;
    return math.max(compactScore, tokenScore);
  }

  /// Default acceptance threshold for "did you mean" results.
  static const double threshold = 0.7;
}
