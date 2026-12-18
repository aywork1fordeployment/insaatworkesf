import 'package:cached_network_image/cached_network_image.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

import '../../core/format.dart';
import '../../data/models.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    this.discountRate,
  });

  final Product product;
  final num? discountRate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final rate = discountRate ?? 0;
    final price = discountedPrice(product.price, rate);
    final img = optimizeImage(product.imageUrl, width: 400);
    final outOfStock = product.stock <= 0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: CupertinoColors.secondarySystemGroupedBackground
              .resolveFrom(context),
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (img != null)
                    CachedNetworkImage(imageUrl: img, fit: BoxFit.cover)
                  else
                    const ColoredBox(color: CupertinoColors.systemGrey5),
                  if (rate > 0)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: _Badge('%${rate.toStringAsFixed(0)}',
                          CupertinoColors.systemRed),
                    ),
                  if (outOfStock)
                    const Positioned(
                      right: 8,
                      top: 8,
                      child: _Badge('Tükendi', CupertinoColors.systemGrey),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, height: 1.25),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formatPrice(price),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: CupertinoTheme.of(context).primaryColor,
                    ),
                  ),
                  if (rate > 0)
                    Text(
                      formatPrice(product.price),
                      style: TextStyle(
                        fontSize: 13,
                        decoration: TextDecoration.lineThrough,
                        color: CupertinoColors.secondaryLabel.resolveFrom(context),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: CupertinoColors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
}

/// 2 sütunlu ürün ızgarası (sliver).
class ProductGrid extends StatelessWidget {
  const ProductGrid({
    super.key,
    required this.products,
    required this.rates,
    required this.onTap,
  });

  final List<Product> products;
  final Map<String, num> rates;
  final void Function(Product) onTap;

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 220,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.62,
          ),
          itemCount: products.length,
          itemBuilder: (_, i) => ProductCard(
            product: products[i],
            discountRate: rates[products[i].id],
            onTap: () => onTap(products[i]),
          ),
        ),
      );
}

/// Yükleniyor / hata / boş durumları için ortak sliver.
class StatusSliver extends StatelessWidget {
  const StatusSliver({super.key, this.error, this.message, this.onRetry});

  final Object? error;
  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: error == null && message == null
              ? const CupertinoActivityIndicator()
              : Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        error != null
                            ? CupertinoIcons.wifi_slash
                            : CupertinoIcons.cube_box,
                        size: 44,
                        color: CupertinoColors.secondaryLabel.resolveFrom(context),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        error != null
                            ? 'Bağlantı kurulamadı. İnternetini kontrol edip tekrar dene.'
                            : message!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color:
                              CupertinoColors.secondaryLabel.resolveFrom(context),
                        ),
                      ),
                      if (onRetry != null) ...[
                        const SizedBox(height: 12),
                        CupertinoButton(
                          onPressed: onRetry,
                          child: const Text('Tekrar dene'),
                        ),
                      ],
                    ],
                  ),
                ),
        ),
      );
}
