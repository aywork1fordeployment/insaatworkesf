import 'package:intl/intl.dart';

final _tl = NumberFormat.currency(locale: 'tr_TR', symbol: '₺', decimalDigits: 2);

String formatPrice(num value) => _tl.format(value);

/// Sitedeki optimizeUrl ile aynı: Cloudinary görselini istenen genişlikte ister.
/// Görseller Türkiye'deki sunucuya taşınınca bu fonksiyon güncellenecek.
String? optimizeImage(String? url, {int width = 600}) {
  if (url == null || url.isEmpty) return null;
  if (!url.contains('cloudinary.com')) return url;
  return url.replaceFirst('/upload/', '/upload/w_$width,q_auto,f_auto/');
}
