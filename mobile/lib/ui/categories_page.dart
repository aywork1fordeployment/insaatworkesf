import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../state/providers.dart';
import 'widgets/product_card.dart';

class CategoriesPage extends ConsumerWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider);
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      child: CustomScrollView(
        slivers: [
          const CupertinoSliverNavigationBar(largeTitle: Text('Kategoriler')),
          ...catalog.when(
            loading: () => [const StatusSliver()],
            error: (e, _) =>
                [StatusSliver(error: e, onRetry: () => ref.invalidate(catalogProvider))],
            data: (c) => [
              SliverToBoxAdapter(
                child: CupertinoListSection.insetGrouped(
                  children: [
                    for (final cat in c.categories)
                      CupertinoListTile(
                        title: Text(cat),
                        additionalInfo: Text(
                          '${c.products.where((p) => p.category == cat).length}',
                        ),
                        trailing: const CupertinoListTileChevron(),
                        onTap: () => context.push(
                            '/kategoriler/${Uri.encodeComponent(cat)}'),
                      ),
                  ],
                ),
              ),
            ],
          ),
          SliverPadding(padding: MediaQuery.paddingOf(context).copyWith(top: 0)),
        ],
      ),
    );
  }
}

class CategoryProductsPage extends ConsumerWidget {
  const CategoryProductsPage({super.key, required this.category});
  final String category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider);
    return CupertinoPageScaffold(
      child: CustomScrollView(
        slivers: [
          CupertinoSliverNavigationBar(
            largeTitle: Text(category),
            previousPageTitle: 'Kategoriler',
          ),
          ...catalog.when(
            loading: () => [const StatusSliver()],
            error: (e, _) =>
                [StatusSliver(error: e, onRetry: () => ref.invalidate(catalogProvider))],
            data: (c) {
              final list =
                  c.products.where((p) => p.category == category).toList();
              if (list.isEmpty) {
                return [const StatusSliver(message: 'Bu kategoride ürün yok.')];
              }
              return [
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
                ProductGrid(
                  products: list,
                  rates: c.discountRates,
                  onTap: (p) => context.push('/urun/${p.id}', extra: p),
                ),
              ];
            },
          ),
          SliverPadding(padding: MediaQuery.paddingOf(context).copyWith(top: 0)),
        ],
      ),
    );
  }
}
