# 🚨 Kişisel Veri İhlali Müdahale ve 72 Saat Bildirim Planı

**Veri Sorumlusu:** ESF Yapı ve İnşaat Malzemeleri (Ilıca, Hoca Ahmet Yesevi Mah. No: 19/B, 25700 Aziziye / Erzurum)  
**İletişim:** `esfyapi@hotmail.com` · `+90 (532) 358 17 92`  
**Yasal Dayanak:** 6698 Sayılı KVKK Madde 12/5 ve Kişisel Verileri Koruma Kurulu'nun 24.01.2019 tarihli, 2019/10 sayılı Kararı.

---

## 1. Kritik Yasal Süre Kuralı (72 Saat)
İşlenen kişisel verilerin kanuni olmayan yollarla başkaları tarafından elde edilmesi (yetkisiz erişim, veritabanı anahtarı sızıntısı, RLS yapılandırma hatası, yönetici hesabı ele geçirilmesi vb.) hâlinde, veri sorumlusu bu durumu **öğrendiği tarihten itibaren gecikmeksizin ve en geç 72 SAAT içinde** Kişisel Verileri Koruma Kuruluna (`https://ihlalbildirimi.kvkk.gov.tr/`) bildirmek ve etkilenen ilgili kişilere tebligat yapmakla yükümlüdür.

---

## 2. Müdahale Rolleri ve Sorumluluklar

| Rol | Sorumlu Birim | Görev Tanımı |
| :--- | :--- | :--- |
| **Teknik Müdahale Sorumlusu** | Sistem / Yazılım Yöneticisi | Sızıntının izole edilmesi, API/JWT anahtarlarının döndürülmesi (`rotate`), RLS politikalarının kilitlenmesi ve `audit_logs` kanıtlarının korunması. |
| **Veri Sorumlusu Yetkilisi** | ESF Yapı Şirket Yetkilisi | KVK Kurulu Veri İhlali Bildirim Modülü üzerinden resmi bildirimin onaylanması ve etkilenen müşterilerin bilgilendirilmesi. |

---

## 3. Saat Saat Eylem Planı (0. Saat – 72. Saat)

### ⏱️ 0 – 4. Saat: Tespit, İzolasyon ve Kanıt Koruma
1. Sızıntıya sebep olan erişim anahtarlarını (Supabase API anahtarları, JWT secret, yönetici parolaları, Cloudinary preset) derhal iptal et ve yenile (`rotate`).
2. Etkilenen uç noktayı veya tabloyu geçici bakım moduna al; tüm tablolarda `ENABLE ROW LEVEL SECURITY` ve `FORCE ROW LEVEL SECURITY` kurallarını doğrula.
3. **Logları Kesinlikle Silme!** `public.audit_logs`, `public.order_logs` ve Supabase Auth/Postgres erişim kayıtlarının salt-okunur (immutable) yedeğini ve SHA-256 özetini al.

### ⏱️ 4 – 24. Saat: Etki ve Kapsam Analizi
1. İhlalden etkilenen **kişi sayısını** ve **veri kategorilerini** (Kimlik: Ad-Soyad; İletişim: E-posta, Telefon; Müşteri İşlem: Sipariş kayıtları) tespit et. *(Sistemde kredi kartı veya özel nitelikli kişisel veri tutulmamaktadır).*
2. İhlalin başlangıç zamanını ve tespit edilme zamanını dakika bazında tutanak altına al.

### ⏱️ 24 – 48. Saat: Resmi Bildirim Hazırlığı
1. KVKK **Kişisel Veri İhlali Bildirim Formu**'nu hazırla (Kesinleşmeyen teknik detaylar varsa Kurul'un 2019/10 sayılı kararı uyarınca mevcut bilgilerle **aşamalı bildirim** başlat).
2. Etkilenen müşterilere gönderilecek açık ve anlaşılır bildirim metnini hazırla (İhlalin zamanı, etkilenen veriler, alınan teknik önlemler, parola sıfırlama yönlendirmesi ve başvuru kanalları).

### ⏱️ 48 – 72. Saat: Kurul Bildirimi ve İlgili Kişi Tebligatı
1. **Resmi Kurul Bildirimi:** `https://ihlalbildirimi.kvkk.gov.tr/` üzerinden resmi bildirimi tamamla ve başvuru takip numarasını şirket arşivinde sakla.
2. **İlgili Kişi Bildirimi:** Etkilenen müşterilere kayıtlı e-posta/telefon üzerinden doğrudan, doğrudan ulaşılamayan durumlarda ise `https://www.esfyapi.tr` ana sayfasından açık duyuru ile bildirim yap.
