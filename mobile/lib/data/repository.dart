import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';

class Catalog {
  Catalog(this.products, this.discountRates);
  final List<Product> products;

  /// product_id -> indirim oranı (%)
  final Map<String, num> discountRates;

  List<String> get categories {
    final set = <String>{
      for (final p in products)
        if (p.category != null && p.category!.isNotEmpty) p.category!,
    };
    return set.toList()..sort((a, b) => a.compareTo(b));
  }
}

class Repository {
  Repository(this._db);
  final SupabaseClient _db;

  String get _now => DateTime.now().toUtc().toIso8601String();

  Future<Catalog> fetchCatalog() async {
    final results = await Future.wait([
      _db.from('products').select().order('created_at', ascending: false),
      _db
          .from('discounts')
          .select()
          .eq('is_active', true)
          .lte('start_date', _now)
          .gte('end_date', _now),
    ]);
    final products = results[0].map(Product.fromJson).toList();
    final rates = <String, num>{
      for (final d in results[1])
        '${d['product_id']}': d['rate'] is num
            ? d['rate']
            : num.tryParse('${d['rate']}') ?? 0,
    };
    return Catalog(products, rates);
  }

  Future<List<Variant>> fetchVariants(Product p) async {
    final rows = await _db
        .from('product_variants')
        .select()
        .eq('product_id', p.id)
        .order('price');
    return [Variant.base(p), ...rows.map(Variant.fromJson)];
  }

  Future<List<Slide>> fetchSlides() async {
    final rows = await _db
        .from('slides')
        .select()
        .eq('is_active', true)
        .order('sort_order');
    return rows.map(Slide.fromJson).toList();
  }

  Future<List<Map<String, dynamic>>> fetchMyOrders() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return [];
    return _db
        .from('orders')
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false);
  }

  /// Sitedeki Cart.jsx ile aynı kayıt şekli.
  Future<void> placeOrder({
    required List<Map<String, dynamic>> items,
    required num total,
    String? note,
  }) async {
    final uid = _db.auth.currentUser!.id;
    final order = await _db
        .from('orders')
        .insert({
          'user_id': uid,
          'status': 'pending',
          'total_price': total,
          'customer_note': (note == null || note.isEmpty) ? null : note,
          'order_items': items,
        })
        .select()
        .single();
    await _db.from('order_logs').insert({
      'order_id': order['id'],
      'action': 'siparis_olusturuldu',
      'note': 'Mobil uygulamadan yeni sipariş. Tutar: ₺${total.toStringAsFixed(2)}',
    });
  }

  /// supabase/hesap_silme.sql ile eklenen fonksiyon (App Store 5.1.1(v)).
  Future<void> deleteMyAccount() async {
    await _db.rpc('delete_my_account');
    await _db.auth.signOut();
  }
}
