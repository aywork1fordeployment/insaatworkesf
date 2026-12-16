// Türkçe uyumlu arama: büyük/küçük harf ve ş/ğ/ü/ö/ç/ı/İ farkını yok sayar.
export const normalizeTr = (str = '') =>
  String(str)
    .toLocaleLowerCase('tr')
    .replace(/ı/g, 'i')
    .replace(/ğ/g, 'g')
    .replace(/ü/g, 'u')
    .replace(/ş/g, 's')
    .replace(/ö/g, 'o')
    .replace(/ç/g, 'c')
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .replace(/\s+/g, ' ')
    .trim()

// Aranan her kelime metinlerden birinde geçiyorsa eşleşir ("permolit tavan" gibi).
export const matchesSearch = (query, ...fields) => {
  const words = normalizeTr(query).split(' ').filter(Boolean)
  if (words.length === 0) return true
  const haystack = fields.map(normalizeTr).join(' ')
  return words.every(w => haystack.includes(w))
}
