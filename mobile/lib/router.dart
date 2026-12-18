import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';

import 'data/models.dart';
import 'ui/account_page.dart';
import 'ui/cart_page.dart';
import 'ui/categories_page.dart';
import 'ui/home_page.dart';
import 'ui/product_page.dart';
import 'ui/search_page.dart';
import 'ui/shell.dart';

final router = GoRouter(
  initialLocation: '/',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/', builder: (_, _) => const HomePage()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/kategoriler',
            builder: (_, _) => const CategoriesPage(),
            routes: [
              GoRoute(
                path: ':cat',
                builder: (_, s) => CategoryProductsPage(
                    category: Uri.decodeComponent(s.pathParameters['cat']!)),
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/sepet', builder: (_, _) => const CartPage()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/hesap', builder: (_, _) => const AccountPage()),
        ]),
      ],
    ),
    // Ürün detayı ve arama tam ekran açılır, alt çubuk gizlenir.
    // /urun/:id sitedeki adresle aynı, bildirimden de buraya gelinecek.
    GoRoute(
      path: '/urun/:id',
      builder: (_, s) => ProductPage(
        productId: s.pathParameters['id']!,
        initial: s.extra is Product ? s.extra as Product : null,
      ),
    ),
    GoRoute(
      path: '/ara',
      pageBuilder: (_, s) => CupertinoPage(
        key: s.pageKey,
        fullscreenDialog: true,
        child: const SearchPage(),
      ),
    ),
  ],
);
