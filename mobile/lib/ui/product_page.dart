import 'package:cached_network_image/cached_network_image.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../data/models.dart';
import '../state/providers.dart';
import 'widgets/glass.dart';
import 'widgets/product_card.dart';

class ProductPage extends ConsumerWidget {
  const ProductPage({super.key, required this.productId, this.initial});

  final String productId;
  final Product? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider);
    final product = initial ??
        catalog.value?.products.where((p) => p.id == productId).firstOrNull;

    if (product == null) {
      return CupertinoPageScaffold(
        navigationBar: const CupertinoNavigationBar(),
        child: CustomScrollView(slivers: [
          catalog.isLoading
              ? const StatusSliver()
              : const StatusSliver(message: 'Ürün bulunamadı.'),
        ]),
      );
    }
    final rate = catalog.value?.discountRates[product.id];
    return _ProductView(product: product, discountRate: rate);
  }
}

class _ProductView extends ConsumerStatefulWidget {
  const _ProductView({required this.product, this.discountRate});
  final Product product;
  final num? discountRate;

  @override
  ConsumerState<_ProductView> createState() => _ProductViewState();
}

class _ProductViewState extends ConsumerState<_ProductView> {
  String _variantId = 'base';
  int _qty = 1;

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final variants =
        ref.watch(variantsProvider(p)).value ?? [Variant.base(p)];
    final selected = variants.firstWhere((v) => v.id == _variantId,
        orElse: () => variants.first);
    // İndirim sadece ana üründe geçerli (sitedeki kural).
    final rate = selected.isBase ? (widget.discountRate ?? 0) : 0;
    final price = discountedPrice(selected.price, rate);
    final inStock = selected.stock > 0;
    final img = optimizeImage(p.imageUrl, width: 1000);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(p.name, overflow: TextOverflow.ellipsis),
      ),
      child: Stack(
        children: [
          ListView(
            padding: EdgeInsets.only(bottom: bottom + 110),
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: img == null
                    ? const ColoredBox(color: CupertinoColors.systemGrey5)
                    : CachedNetworkImage(imageUrl: img, fit: BoxFit.cover),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (p.category != null)
                      Text(p.category!.toUpperCase(),
                          style: TextStyle(fontSize: 13, color: secondary)),
                    const SizedBox(height: 4),
                    Text(p.name,
                        style: const TextStyle(
                            fontSize: 28, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatPrice(price),
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: CupertinoTheme.of(context).primaryColor,
                          ),
                        ),
                        if (rate > 0) ...[
                          const SizedBox(width: 8),
                          Text(
                            formatPrice(selected.price),
                            style: TextStyle(
                              fontSize: 15,
                              color: secondary,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      !inStock
                          ? 'Stokta yok'
                          : selected.stock <= 5
                              ? 'Son ${selected.stock} adet'
                              : 'Stokta',
                      style: TextStyle(
                        fontSize: 15,
                        color: !inStock
                            ? CupertinoColors.systemRed.resolveFrom(context)
                            : selected.stock <= 5
                                ? CupertinoColors.systemOrange
                                    .resolveFrom(context)
                                : CupertinoColors.systemGreen
                                    .resolveFrom(context),
                      ),
                    ),
                  ],
                ),
              ),
              if (variants.length > 1)
                CupertinoListSection.insetGrouped(
                  header: const Text('SEÇENEKLER'),
                  children: [
                    for (final v in variants)
                      CupertinoListTile(
                        title: Text(v.label),
                        subtitle: v.stock <= 0 ? const Text('Tükendi') : null,
                        additionalInfo: Text(formatPrice(v.price)),
                        trailing: v.id == selected.id
                            ? Icon(CupertinoIcons.check_mark,
                                color: CupertinoTheme.of(context).primaryColor)
                            : null,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _variantId = v.id;
                            _qty = 1;
                          });
                        },
                      ),
                  ],
                ),
              if (p.description != null && p.description!.trim().isNotEmpty)
                CupertinoListSection.insetGrouped(
                  header: const Text('AÇIKLAMA'),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(p.description!,
                          style: const TextStyle(fontSize: 17, height: 1.4)),
                    ),
                  ],
                ),
            ],
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: bottom > 0 ? bottom : 16,
            child: Glass(
              radius: 28,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    _Stepper(
                      value: _qty,
                      max: selected.stock,
                      onChanged: inStock ? (v) => setState(() => _qty = v) : null,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: CupertinoButton.filled(
                        borderRadius: BorderRadius.circular(22),
                        onPressed: inStock ? () => _add(p, selected, price) : null,
                        child: Text(inStock ? 'Sepete Ekle' : 'Tükendi'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _add(Product p, Variant v, num price) {
    ref.read(cartProvider.notifier).add(CartLine(
          productId: p.id,
          variantId: v.isBase ? null : v.id,
          name: p.name,
          variantLabel: v.label,
          imageUrl: p.imageUrl,
          price: price,
          quantity: _qty,
        ));
    HapticFeedback.mediumImpact();
    showCupertinoDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Sepete eklendi'),
        content: Text('$_qty adet ${p.name}'),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.value, required this.max, this.onChanged});
  final int value;
  final int max;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    // Dokunma alanları en az 44x44 pt (HIG).
    Widget btn(IconData icon, int next, String label) => SizedBox.square(
          dimension: 44,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: onChanged == null || next < 1 || next > max
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    onChanged!(next);
                  },
            child: Icon(icon, semanticLabel: label),
          ),
        );
    return Row(
      children: [
        btn(CupertinoIcons.minus, value - 1, 'Azalt'),
        SizedBox(
          width: 28,
          child: Text('$value',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        ),
        btn(CupertinoIcons.plus, value + 1, 'Artır'),
      ],
    );
  }
}
