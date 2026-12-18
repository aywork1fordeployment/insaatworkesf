import 'package:esf_yapi/core/search.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Türkçe karakter ve büyük harf farkı yok sayılır', () {
    expect(normalizeTr('İÇ CEPHE Boyası'), 'ic cephe boyasi');
    expect(matchesSearch('permolit tavan', ['Permolit Tavan Boyası']), isTrue);
    expect(matchesSearch('ışık', ['ISIK Astar']), isTrue);
    expect(matchesSearch('dış cephe', ['İç Cephe']), isFalse);
  });
}
