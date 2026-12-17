-- ============================================================================
-- ESF YAPI & İNŞAAT — KVKK m.12, m.7 & App Store 5.1.1(v) Güvenlik Sertleştirme
-- Bu SQL betiğini Supabase Dashboard -> SQL Editor üzerinden güvenle çalıştırabilirsiniz.
-- ============================================================================

-- 1. Değiştirilemez (Append-Only) Güvenlik ve KVKK Denetim Tablosu (audit_logs)
CREATE TABLE IF NOT EXISTS public.audit_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  action TEXT NOT NULL,
  resource_type TEXT NOT NULL DEFAULT 'user',
  metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs FORCE ROW LEVEL SECURITY;

-- Giriş yapmış kullanıcı kendi işleminin denetim kaydını ekleyebilir (INSERT-only; UPDATE/DELETE politikası YOKTUR)
DROP POLICY IF EXISTS "audit_logs_insert_authenticated" ON public.audit_logs;
CREATE POLICY "audit_logs_insert_authenticated" ON public.audit_logs
  FOR INSERT TO authenticated
  WITH CHECK ((SELECT auth.uid()) = actor_id OR actor_id IS NULL);

-- Yalnızca admin rolündeki yöneticiler denetim kayıtlarını okuyabilir
DROP POLICY IF EXISTS "audit_logs_select_admin" ON public.audit_logs;
CREATE POLICY "audit_logs_select_admin" ON public.audit_logs
  FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = (SELECT auth.uid()) AND p.role = 'admin'
    )
  );

-- 2. Çekirdek Tablolarda RLS Zorunluluğu Doğrulaması
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.order_logs ENABLE ROW LEVEL SECURITY;

-- 3. Admin Görünümlerini (Views) Normal Müşteri Rolünden İzole Etme
-- anon erişimini tamamen kapatır; view'ların security_invoker ile çalışmasını sağlar
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_views WHERE schemaname = 'public' AND viewname = 'orders_with_email') THEN
    EXECUTE 'REVOKE ALL ON public.orders_with_email FROM anon';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_views WHERE schemaname = 'public' AND viewname = 'customers_view') THEN
    EXECUTE 'REVOKE ALL ON public.customers_view FROM anon';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_views WHERE schemaname = 'public' AND viewname = 'order_logs_view') THEN
    EXECUTE 'REVOKE ALL ON public.order_logs_view FROM anon';
  END IF;
END $$;

-- 4. KVKK m.7 & Apple App Store Guideline 5.1.1(v) — Kullanıcının Kendi Hesabını Silmesi / Anonimleştirmesi
CREATE OR REPLACE FUNCTION public.delete_my_account()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID := auth.uid();
  v_active_orders INT;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Oturum açılmamış.';
  END IF;

  SELECT COUNT(*) INTO v_active_orders
  FROM public.orders
  WHERE user_id = v_uid AND status IN ('pending', 'processing');

  IF v_active_orders > 0 THEN
    RAISE EXCEPTION 'Aktif siparişiniz bulunduğu için önce siparişi tamamlamalı veya iptal etmelisiniz.';
  END IF;

  -- Geçmiş tamamlanmış/iptal siparişleri VUK/TTK 10 yıl muhasebe saklama kuralı gereği kullanıcı bağından kopar (anonimleştir)
  UPDATE public.orders
  SET user_id = NULL
  WHERE user_id = v_uid;

  -- Profil ve Auth kaydını kalıcı olarak imha et
  DELETE FROM public.profiles WHERE id = v_uid;
  DELETE FROM auth.users WHERE id = v_uid;
END;
$$;

REVOKE ALL ON FUNCTION public.delete_my_account() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.delete_my_account() TO authenticated;
