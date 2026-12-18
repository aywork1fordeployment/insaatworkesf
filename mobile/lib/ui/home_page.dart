import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/models.dart';
import '../state/providers.dart';
import 'widgets/product_card.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider);
    final slides = ref.watch(slidesProvider).value ?? const <Slide>[];

    Future<void> refresh() async {
      ref.invalidate(slidesProvider);
      ref.invalidate(catalogProvider);
      await ref.read(catalogProvider.future);
    }

    return CupertinoPageScaffold(
      child: CustomScrollView(
        slivers: [
          const CupertinoSliverNavigationBar(largeTitle: Text('ESF Yapı')),
          CupertinoSliverRefreshControl(onRefresh: refresh),
          if (slides.isNotEmpty)
            SliverToBoxAdapter(child: _SlideCarousel(slides: slides)),
          ...catalog.when(
            loading: () => [const StatusSliver()],
            error: (e, _) =>
                [StatusSliver(error: e, onRetry: () => ref.invalidate(catalogProvider))],
            data: (c) => [
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 20, 20, 10),
                  child: Text(
                    'Tüm Ürünler',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              ProductGrid(
                products: c.products,
                rates: c.discountRates,
                onTap: (p) => context.push('/urun/${p.id}', extra: p),
              ),
            ],
          ),
          SliverPadding(padding: MediaQuery.paddingOf(context).copyWith(top: 0)),
        ],
      ),
    );
  }
}

class _SlideCarousel extends StatelessWidget {
  const _SlideCarousel({required this.slides});
  final List<Slide> slides;

  @override
  Widget build(BuildContext context) {
    final primary = CupertinoTheme.of(context).primaryColor;
    return SizedBox(
      height: 168,
      child: PageView.builder(
        controller: PageController(viewportFraction: 0.9),
        itemCount: slides.length,
        itemBuilder: (_, i) {
          final s = slides[i];
          return GestureDetector(
            onTap: s.productId == null
                ? null
                : () => context.push('/urun/${s.productId}'),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  colors: [primary, const Color(0xFF1E3A8A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (s.badge != null || s.discountText != null)
                    Text(
                      (s.discountText ?? s.badge)!,
                      style: const TextStyle(
                        color: CupertinoColors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (s.title != null)
                    Text(
                      s.title!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CupertinoColors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if (s.description != null)
                    Text(
                      s.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: CupertinoColors.white.withValues(alpha: 0.8),
                        fontSize: 15,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
