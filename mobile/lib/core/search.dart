/// Sitedeki src/lib/search.js ile aynı mantık: büyük/küçük harf ve
/// ş/ğ/ü/ö/ç/ı/İ farkını yok sayar, her kelime eşleşmeli.
String normalizeTr(String? input) {
  if (input == null) return '';
  const map = {
    'İ': 'i', 'I': 'i', 'ı': 'i', 'Ğ': 'g', 'ğ': 'g', 'Ü': 'u', 'ü': 'u',
    'Ş': 's', 'ş': 's', 'Ö': 'o', 'ö': 'o', 'Ç': 'c', 'ç': 'c',
    'â': 'a', 'Â': 'a', 'î': 'i', 'Î': 'i', 'û': 'u', 'Û': 'u',
  };
  final buf = StringBuffer();
  for (final ch in input.split('')) {
    buf.write(map[ch] ?? ch.toLowerCase());
  }
  return buf.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

bool matchesSearch(String query, List<String?> fields) {
  final words = normalizeTr(query).split(' ').where((w) => w.isNotEmpty);
  if (words.isEmpty) return true;
  final haystack = fields.map(normalizeTr).join(' ');
  return words.every(haystack.contains);
}
