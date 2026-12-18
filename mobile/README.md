# ESF Yapı mobil uygulaması (Flutter)

iOS ve Android için tek kod. Apple görünümü `cupertino_ui` paketiyle yapılır,
veriler sitedeki Supabase veritabanından gelir (aynı tablolar, aynı RLS kuralları).

## Çalıştırma

1. Flutter 3.50 veya üstü kurulu olmalı (`flutter --version`).
2. `env.example.json` dosyasını `env.json` adıyla kopyala, içine Supabase adresini ve anon anahtarı yaz.
   `env.json` repoya girmez.
3. `flutter pub get`
4. `flutter run --dart-define-from-file=env.json`

iOS derlemesi Mac gerektirir. Windows'tan Codemagic ile bulutta derlenip TestFlight'a yüklenecek.

## Yapı

- `lib/core` : ayarlar, Türkçe arama, fiyat biçimi, tema
- `lib/data` : modeller ve Supabase sorguları (site ile aynı)
- `lib/state` : Riverpod sağlayıcıları, sepet (telefonda saklanır)
- `lib/ui` : ekranlar ve cam efektli alt menü

## Mağaza öncesi açık işler

- Uygulama içi kayıt ekranı (KVKK aydınlatma bağlantısıyla)
- Sipariş durumu bildirimleri (Firebase + Supabase Edge Function)
- Uygulama ikonu ve açılış ekranı
- Paket kimliği şimdilik `tr.esfyapi.app`; mağaza kaydından önce kesinleşmeli
- Hesap silme için `supabase/kvkk_ikinci_tur.sql` çalıştırılmış olmalı
