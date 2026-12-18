import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import '../core/format.dart';
import '../state/providers.dart';

const _statusLabels = {
  'pending': 'Bekliyor',
  'processing': 'Hazırlanıyor',
  'completed': 'Tamamlandı',
  'cancelled': 'İptal',
};

class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).value;
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          const CupertinoSliverNavigationBar(largeTitle: Text('Hesabım')),
          if (session == null)
            const SliverToBoxAdapter(child: _LoginForm())
          else
            _Profile(email: session.user.email ?? ''),
          const SliverToBoxAdapter(child: _LegalSection()),
          SliverPadding(padding: MediaQuery.paddingOf(context).copyWith(top: 0)),
        ],
      ),
    );
  }
}

class _LoginForm extends StatefulWidget {
  const _LoginForm();

  @override
  State<_LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<_LoginForm> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: _email.text.trim(),
        password: _password.text,
      );
    } on AuthException {
      setState(() => _error = 'E-posta veya şifre hatalı.');
    } catch (_) {
      setState(() => _error = 'Bağlantı kurulamadı.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CupertinoFormSection.insetGrouped(
            header: const Text('GİRİŞ YAP'),
            footer: _error == null
                ? null
                : Text(_error!,
                    style: TextStyle(
                        color: CupertinoColors.systemRed.resolveFrom(context))),
            children: [
              CupertinoTextFormFieldRow(
                controller: _email,
                prefix: const Text('E-posta'),
                placeholder: 'ornek@mail.com',
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
              ),
              CupertinoTextFormFieldRow(
                controller: _password,
                prefix: const Text('Şifre'),
                placeholder: 'Şifren',
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: (_) => _login(),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: CupertinoButton.filled(
              onPressed: _busy ? null : _login,
              child: _busy
                  ? const CupertinoActivityIndicator(color: CupertinoColors.white)
                  : const Text('Giriş Yap'),
            ),
          ),
          // Uygulama içi kayıt (KVKK onay kutularıyla) bir sonraki adımda eklenecek.
          CupertinoButton(
            onPressed: () => launchUrl(Uri.parse('https://www.esfyapi.tr/kayit-ol')),
            child: const Text('Hesabın yok mu? Kayıt ol'),
          ),
        ],
      );
}

class _Profile extends ConsumerWidget {
  const _Profile({required this.email});
  final String email;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(myOrdersProvider);
    return SliverList.list(children: [
      CupertinoListSection.insetGrouped(
        children: [
          CupertinoListTile(
            leading: const Icon(CupertinoIcons.person_crop_circle),
            title: Text(email),
          ),
        ],
      ),
      CupertinoListSection.insetGrouped(
        header: const Text('SİPARİŞLERİM'),
        children: orders.when(
          loading: () => [const Padding(
              padding: EdgeInsets.all(16), child: CupertinoActivityIndicator())],
          error: (_, _) => [const CupertinoListTile(title: Text('Siparişler yüklenemedi.'))],
          data: (list) => list.isEmpty
              ? [const CupertinoListTile(title: Text('Henüz siparişin yok.'))]
              : [
                  for (final o in list)
                    CupertinoListTile(
                      title: Text(formatPrice(o['total_price'] as num? ?? 0)),
                      subtitle: Text(_date(o['created_at'])),
                      additionalInfo: Text(_statusLabels[o['status']] ?? 'Bekliyor'),
                    ),
                ],
        ),
      ),
      CupertinoListSection.insetGrouped(
        children: [
          CupertinoListTile(
            title: const Text('Çıkış Yap'),
            onTap: () => Supabase.instance.client.auth.signOut(),
          ),
          CupertinoListTile(
            title: Text('Hesabımı Sil',
                style: TextStyle(
                    color: CupertinoColors.systemRed.resolveFrom(context))),
            onTap: () => _confirmDelete(context, ref),
          ),
        ],
      ),
    ]);
  }

  static String _date(dynamic iso) {
    final d = DateTime.tryParse('$iso')?.toLocal();
    if (d == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  /// App Store 5.1.1(v): hesap uygulama içinden silinebilmeli.
  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Hesabın silinsin mi?'),
        content: const Text(
            'Profilin ve kişisel bilgilerin kalıcı olarak silinir. Geçmiş siparişler yasal saklama süresince kimliğinden ayrılarak tutulur. Bu işlem geri alınamaz.'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hesabı Sil'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(repositoryProvider).deleteMyAccount();
      ref.read(cartProvider.notifier).clear();
    } catch (_) {
      if (!context.mounted) return;
      await showCupertinoDialog<void>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: const Text('Hesap silinemedi'),
          content: const Text('Lütfen daha sonra tekrar dene.'),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tamam'),
            ),
          ],
        ),
      );
    }
  }
}

class _LegalSection extends StatelessWidget {
  const _LegalSection();

  @override
  Widget build(BuildContext context) => CupertinoListSection.insetGrouped(
        header: const Text('YASAL'),
        children: [
          CupertinoListTile(
            title: const Text('KVKK Aydınlatma Metni'),
            trailing: const CupertinoListTileChevron(),
            onTap: () => launchUrl(Uri.parse(AppConfig.kvkkUrl)),
          ),
          CupertinoListTile(
            title: const Text('Gizlilik Politikası'),
            trailing: const CupertinoListTileChevron(),
            onTap: () => launchUrl(Uri.parse(AppConfig.privacyUrl)),
          ),
        ],
      );
}

