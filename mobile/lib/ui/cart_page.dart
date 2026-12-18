import 'package:cached_network_image/cached_network_image.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/format.dart';
import '../state/providers.dart';
import 'widgets/product_card.dart';

class CartPage extends ConsumerStatefulWidget {
  const CartPage({super.key});

  @override
  ConsumerState<CartPage> createState() => _CartPageState();
}

class _CartPageState extends ConsumerState<CartPage> {
  final _note = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lines = ref.watch(cartProvider);
    final total = ref.watch(cartTotalProvider);
    final loggedIn = ref.watch(sessionProvider).value != null;
    final cart = ref.read(cartProvider.notifier);

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          const CupertinoSliverNavigationBar(largeTitle: Text('Sepet')),
          if (lines.isEmpty)
            const StatusSliver(message: 'Sepetin boş.')
          else ...[
            SliverToBoxAdapter(
              child: CupertinoListSection.insetGrouped(
                footer: const Text('Silmek için satırı sola kaydır.'),
                children: [
                  for (final l in lines)
                    Dismissible(
                      key: ValueKey(l.key),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        color: CupertinoColors.systemRed,
                        child: const Icon(CupertinoIcons.delete,
                            color: CupertinoColors.white),
                      ),
                      onDismissed: (_) => cart.setQuantity(l.key, 0),
                      child: CupertinoListTile(
                        leadingSize: 52,
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: l.imageUrl == null
                              ? const ColoredBox(
                                  color: CupertinoColors.systemGrey5)
                              : CachedNetworkImage(
                                  imageUrl:
                                      optimizeImage(l.imageUrl, width: 120)!,
                                  fit: BoxFit.cover),
                        ),
                        title: Text(l.name),
                        subtitle: Text(
                            '${l.variantLabel ?? ''}  ${formatPrice(l.price)}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _qtyBtn(CupertinoIcons.minus_circle,
                                () => cart.setQuantity(l.key, l.quantity - 1)),
                            Text('${l.quantity}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            _qtyBtn(CupertinoIcons.plus_circle,
                                () => cart.setQuantity(l.key, l.quantity + 1)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SliverToBoxAdapter(
              child: CupertinoListSection.insetGrouped(
                header: const Text('SİPARİŞ NOTU'),
                children: [
                  CupertinoTextField.borderless(
                    controller: _note,
                    padding: const EdgeInsets.all(16),
                    placeholder: 'Teslimat ya da ürünle ilgili notun (isteğe bağlı)',
                    maxLines: 3,
                    minLines: 2,
                  ),
                ],
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Text('Toplam', style: TextStyle(fontSize: 17)),
                        const Spacer(),
                        Text(formatPrice(total),
                            style: const TextStyle(
                                fontSize: 22, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    CupertinoButton.filled(
                      onPressed: _sending
                          ? null
                          : loggedIn
                              ? () => _order(lines, total)
                              : () => context.go('/hesap'),
                      child: _sending
                          ? const CupertinoActivityIndicator(
                              color: CupertinoColors.white)
                          : Text(loggedIn
                              ? 'Siparişi Gönder'
                              : 'Sipariş için giriş yap'),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Online ödeme alınmaz. Siparişin onaylanınca seninle iletişime geçilir.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: CupertinoColors.secondaryLabel.resolveFrom(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          SliverPadding(padding: MediaQuery.paddingOf(context).copyWith(top: 0)),
        ],
      ),
    );
  }

  Widget _qtyBtn(IconData icon, VoidCallback onTap) => SizedBox.square(
        dimension: 44,
        child: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Icon(icon),
        ),
      );

  Future<void> _order(List<CartLine> lines, num total) async {
    setState(() => _sending = true);
    try {
      await ref.read(repositoryProvider).placeOrder(
            items: lines.map((l) => l.toOrderItem()).toList(),
            total: total,
            note: _note.text.trim(),
          );
      ref.read(cartProvider.notifier).clear();
      _note.clear();
      ref.invalidate(myOrdersProvider);
      HapticFeedback.heavyImpact();
      if (!mounted) return;
      await showCupertinoDialog<void>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: const Text('Siparişin alındı'),
          content: const Text('Durumunu Hesabım > Siparişlerim bölümünden takip edebilirsin.'),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tamam'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      await showCupertinoDialog<void>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: const Text('Sipariş gönderilemedi'),
          content: const Text('Lütfen bağlantını kontrol edip tekrar dene.'),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tamam'),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }
}
