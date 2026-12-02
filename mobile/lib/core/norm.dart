/// Folds Arabic and Latin names so spelling variants compare equal
/// ("العفاسي", "العَفاسي", "Al-Afasy", "Alafasy").
class Norm {
  static const _arabicMap = <String, String>{
    'أ': 'ا',
    'إ': 'ا',
    'آ': 'ا',
    'ٱ': 'ا',
    'ة': 'ه',
    'ى': 'ي',
    'ئ': 'ي',
    'ؤ': 'و',
    'ک': 'ك',
    'ی': 'ي',
  };

  static final _diacritics = RegExp(
    r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640\u0300-\u036F]',
  );

  static final _nonAlnum = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

  /// Lowercases, strips diacritics and punctuation, and unifies Arabic forms.
  static String fold(String input) {
    if (input.isEmpty) return '';
    final buf = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      buf.write(_arabicMap[ch] ?? ch);
    }
    final stripped = buf.toString().replaceAll(_diacritics, '');
    return stripped
        .toLowerCase()
        .replaceAll(_nonAlnum, ' ')
        .trim();
  }

  /// Fold without spaces, for comparing "عبدالباسط" vs "عبد الباسط".
  static String compact(String input) => fold(input).replaceAll(' ', '');

  /// Reports whether every word of [query] occurs in [foldedHaystack].
  static bool match(String foldedHaystack, String query) {
    final q = fold(query);
    if (q.isEmpty) return true;
    final hc = foldedHaystack.replaceAll(' ', '');
    for (final word in q.split(' ')) {
      if (word.isEmpty) continue;
      if (!foldedHaystack.contains(word) && !hc.contains(word)) {
        return false;
      }
    }
    return true;
  }
}
