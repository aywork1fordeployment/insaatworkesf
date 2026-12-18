import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../state/providers.dart';
import 'widgets/glass.dart';

/// iOS 26 düzeni: altta yüzen hap şeklinde sekme çubuğu, sağında ayrı
/// yuvarlak arama butonu. Kenarlardan 21 pt boşluk (HIG).
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const tabs = [
    (CupertinoIcons.house, CupertinoIcons.house_fill, 'Ana Sayfa'),
    (CupertinoIcons.square_grid_2x2, CupertinoIcons.square_grid_2x2_fill, 'Kategoriler'),
    (CupertinoIcons.cart, CupertinoIcons.cart_fill, 'Sepet'),
    (CupertinoIcons.person, CupertinoIcons.person_fill, 'Hesabım'),
  ];

  static const barHeight = 62.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final cartCount = ref.watch(cartCountProvider);

    return CupertinoPageScaffold(
      child: Stack(
        children: [
          // Sayfalar, alt çubuğun altında kalmasın diye ek boşluk alır.
          MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: MediaQuery.paddingOf(context)
                  .copyWith(bottom: bottomInset + barHeight + 12),
            ),
            child: shell,
          ),
          if (!keyboardOpen)
            Positioned(
              left: 21,
              right: 21,
              bottom: bottomInset > 0 ? bottomInset : 21,
              child: Row(
                children: [
                  Expanded(
                    child: Glass(
                      child: SizedBox(
                        height: barHeight,
                        child: Row(
                          children: [
                            for (var i = 0; i < tabs.length; i++)
                              Expanded(
                                child: _TabItem(
                                  icon: tabs[i].$1,
                                  activeIcon: tabs[i].$2,
                                  label: tabs[i].$3,
                                  selected: shell.currentIndex == i,
                                  badge: i == 2 ? cartCount : 0,
                                  onTap: () => _go(i),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Glass(
                    radius: barHeight / 2,
                    child: SizedBox.square(
                      dimension: barHeight,
                      child: CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () => context.push('/ara'),
                        child: Icon(
                          CupertinoIcons.search,
                          semanticLabel: 'Ara',
                          color: CupertinoColors.label.resolveFrom(context),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _go(int index) {
    HapticFeedback.selectionClick();
    // Seçili sekmeye tekrar dokunulursa o sekmenin başına döner (HIG).
    shell.goBranch(index, initialLocation: index == shell.currentIndex);
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? CupertinoTheme.of(context).primaryColor
        : CupertinoColors.label.resolveFrom(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(selected ? activeIcon : icon, color: color, size: 24),
                if (badge > 0)
                  Positioned(
                    right: -10,
                    top: -4,
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      constraints: const BoxConstraints(minWidth: 18),
                      decoration: BoxDecoration(
                        color: CupertinoColors.systemRed,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badge > 99 ? '99+' : '$badge',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: CupertinoColors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: color,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
