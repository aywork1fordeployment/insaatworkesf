import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/search.dart';
import '../state/providers.dart';
import 'widgets/product_card.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogProvider);
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Ara'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.pop(),
          child: const Text('Kapat'),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: CupertinoSearchTextField(
                  autofocus: true,
                  placeholder: 'Ürün veya kategori ara',
                  onChanged: (v) => setState(() => _q = v),
                ),
              ),
            ),
            ...catalog.when(
              loading: () => [const StatusSliver()],
              error: (e, _) => [
                StatusSliver(
                    error: e, onRetry: () => ref.invalidate(catalogProvider)),
              ],
              data: (c) {
                if (_q.trim().isEmpty) {
                  return [
                    const StatusSliver(
                        message: 'Örneğin "permolit tavan" yazabilirsin.'),
                  ];
                }
                final hits = c.products
                    .where((p) => matchesSearch(
                        _q, [p.name, p.category, p.description]))
                    .toList();
                if (hits.isEmpty) {
                  return [StatusSliver(message: '"$_q" için sonuç bulunamadı.')];
                }
                return [
                  ProductGrid(
                    products: hits,
                    rates: c.discountRates,
                    onTap: (p) => context.push('/urun/${p.id}', extra: p),
                  ),
                ];
              },
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }
}
