import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/models.dart';
import '../data/repository.dart';

final repositoryProvider =
    Provider<Repository>((ref) => Repository(Supabase.instance.client));

final catalogProvider =
    FutureProvider<Catalog>((ref) => ref.watch(repositoryProvider).fetchCatalog());

final slidesProvider =
    FutureProvider<List<Slide>>((ref) => ref.watch(repositoryProvider).fetchSlides());

final variantsProvider = FutureProvider.family<List<Variant>, Product>(
    (ref, p) => ref.watch(repositoryProvider).fetchVariants(p));

/// Oturum durumu: giriş/çıkışta ekranlar kendini yeniler.
final sessionProvider = StreamProvider<Session?>((ref) => Supabase
    .instance.client.auth.onAuthStateChange
    .map((e) => e.session));

final myOrdersProvider = FutureProvider<List<Map<String, dynamic>>>((ref) {
  ref.watch(sessionProvider);
  return ref.watch(repositoryProvider).fetchMyOrders();
});

class CartLine {
  CartLine({
    required this.productId,
    required this.name,
    required this.price,
    required this.quantity,
    this.variantId,
    this.variantLabel,
    this.imageUrl,
  });

  final String productId;
  final String? variantId;
  final String name;
  final String? variantLabel;
  final String? imageUrl;
  final num price;
  final int quantity;

  String get key => '${productId}_${variantId ?? 'base'}';

  CartLine copyWith({int? quantity}) => CartLine(
        productId: productId,
        variantId: variantId,
        name: name,
        variantLabel: variantLabel,
        imageUrl: imageUrl,
        price: price,
        quantity: quantity ?? this.quantity,
      );

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'variantId': variantId,
        'name': name,
        'variantLabel': variantLabel,
        'imageUrl': imageUrl,
        'price': price,
        'quantity': quantity,
      };

  factory CartLine.fromJson(Map<String, dynamic> j) => CartLine(
        productId: j['productId'],
        variantId: j['variantId'],
        name: j['name'],
        variantLabel: j['variantLabel'],
        imageUrl: j['imageUrl'],
        price: j['price'],
        quantity: j['quantity'],
      );

  /// orders.order_items içindeki satır biçimi (sitedeki Cart.jsx ile aynı).
  Map<String, dynamic> toOrderItem() => {
        'product_id': productId,
        'variant_id': variantId,
        'name': name,
        'variant_label': variantLabel,
        'quantity': quantity,
        'price': price,
      };
}

/// Sepet telefonda saklanır, sunucuya sadece sipariş verilince gider.
class CartNotifier extends Notifier<List<CartLine>> {
  static const _key = 'esf-cart';

  @override
  List<CartLine> build() {
    _load();
    return const [];
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return;
    final list = (jsonDecode(raw) as List)
        .map((e) => CartLine.fromJson(e as Map<String, dynamic>))
        .toList();
    state = list;
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode(state.map((e) => e.toJson()).toList()));
  }

  void add(CartLine line) {
    final i = state.indexWhere((e) => e.key == line.key);
    if (i == -1) {
      state = [...state, line];
    } else {
      final copy = [...state];
      copy[i] = copy[i].copyWith(quantity: copy[i].quantity + line.quantity);
      state = copy;
    }
    _save();
  }

  void setQuantity(String key, int quantity) {
    state = quantity <= 0
        ? state.where((e) => e.key != key).toList()
        : [
            for (final e in state)
              e.key == key ? e.copyWith(quantity: quantity) : e,
          ];
    _save();
  }

  void clear() {
    state = const [];
    _save();
  }
}

final cartProvider =
    NotifierProvider<CartNotifier, List<CartLine>>(CartNotifier.new);

final cartCountProvider = Provider<int>(
    (ref) => ref.watch(cartProvider).fold(0, (s, e) => s + e.quantity));

final cartTotalProvider = Provider<num>((ref) =>
    ref.watch(cartProvider).fold<num>(0, (s, e) => s + e.price * e.quantity));
