-- ============================================================================
-- ESF YAPI — KVKK ikinci tur güvenlik düzeltmeleri (18.12.2026)
-- Supabase Dashboard -> SQL Editor'de ÖNCE "A" bölümünü tek başına çalıştırıp
-- sonuçlara bakın, sonra "B" bölümünü çalıştırın. B bölümü tekrar çalıştırılabilir.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- A) KONTROL SORGULARI (sadece okur, hiçbir şeyi değiştirmez)
-- ---------------------------------------------------------------------------

-- A1. orders.user_id boş (NULL) olabiliyor mu? "NO" ise delete_my_account hep hata verir.
select column_name, is_nullable from information_schema.columns
 where table_schema = 'public' and table_name = 'orders' and column_name = 'user_id';

-- A2. orders / profiles / order_logs / audit_logs üzerindeki tüm RLS kuralları.
--     Müşterinin (authenticated) orders üzerinde UPDATE kuralı varsa ve sadece
--     "user_id = auth.uid()" diyorsa, müşteri kendi siparişinin fiyatını/durumunu değiştirebilir.
select tablename, policyname, cmd, roles, qual, with_check from pg_policies
 where schemaname = 'public' and tablename in ('orders','profiles','order_logs','audit_logs')
 order by tablename, cmd;

-- A3. Admin view'ları gerçekten is_admin() filtresi içeriyor mu? (hepsi true olmalı)
select viewname, definition ilike '%is_admin()%' as admin_filtreli from pg_views
 where schemaname = 'public' and viewname in ('customers_view','orders_with_email','order_logs_view');

-- A4. Fonksiyon yetkileri (anon görünmemeli).
select proname, proacl from pg_proc
 where pronamespace = 'public'::regnamespace
   and proname in ('delete_my_account','delete_user_completely','is_admin');

-- ---------------------------------------------------------------------------
-- B) DÜZELTMELER
-- ---------------------------------------------------------------------------

-- B1. Hesap silinince geçmiş siparişler kimlikten ayrılabilsin.
alter table public.orders alter column user_id drop not null;

-- B2. audit_logs: herkes "actor_id boş" kayıt atabiliyordu (sahte kayıt / şişirme).
--     Artık kullanıcı sadece kendi adına kayıt atar. Silme kaydını fonksiyon kendisi yazar.
drop policy if exists "audit_logs_insert_authenticated" on public.audit_logs;
create policy "audit_logs_insert_authenticated" on public.audit_logs
  for insert to authenticated
  with check ((select auth.uid()) = actor_id);

-- B3. delete_my_account v2:
--     - siparişlerdeki serbest metin not (adres/telefon içerebilir) da silinir,
--     - silme kaydı fonksiyonun içinde, kimliksiz olarak yazılır,
--     - aşağıdaki sipariş koruma tetikleyicisi bu işlemi engellemesin diye işaret koyar.
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_active int;
  v_orders int;
begin
  if v_uid is null then
    raise exception 'Oturum açılmamış.';
  end if;

  select count(*) into v_active from public.orders
   where user_id = v_uid and status in ('pending', 'processing');
  if v_active > 0 then
    raise exception 'Aktif siparişiniz bulunduğu için hesap şu an silinemez. Bekleyen siparişi iptal edin ya da tamamlanmasını bekleyin.';
  end if;

  perform set_config('app.kvkk_erasure', 'on', true);

  update public.orders
     set user_id = null, customer_note = null
   where user_id = v_uid;
  get diagnostics v_orders = row_count;

  delete from public.profiles where id = v_uid;
  delete from auth.users where id = v_uid;

  insert into public.audit_logs (actor_id, action, resource_type, metadata)
  values (null, 'DSAR_ERASURE_COMPLETED', 'user',
          jsonb_build_object('anonimlestirilen_siparis', v_orders));
end;
$$;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

-- B4. Sipariş koruması: müşteri kendi siparişinde SADECE "bekliyor -> iptal" yapabilir.
--     Fiyat, ürünler, durum (tamamlandı vb.) ve admin notu müşteri tarafından değiştirilemez.
create or replace function public.orders_customer_update_guard()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null                                   -- SQL editor / service role
     or public.is_admin()
     or current_setting('app.kvkk_erasure', true) = 'on' then
    return new;
  end if;

  if old.status = 'pending' and new.status = 'cancelled'
     and (to_jsonb(new) - 'status' - 'updated_at') = (to_jsonb(old) - 'status' - 'updated_at') then
    return new;
  end if;

  raise exception 'Bu siparişte değişiklik yetkiniz yok.';
end;
$$;
revoke all on function public.orders_customer_update_guard() from public, anon, authenticated;
drop trigger if exists orders_customer_update_guard on public.orders;
create trigger orders_customer_update_guard
  before update on public.orders
  for each row execute function public.orders_customer_update_guard();

-- B5. Profil koruması: müşteri kendi rolünü veya engel durumunu değiştiremez.
--     (Önceki turda rol tetikleyicisi vardı; bu, is_blocked'u da kapsar. İkisi birlikte çalışabilir.)
create or replace function public.profiles_customer_update_guard()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null or public.is_admin() then
    return new;
  end if;
  if new.role is distinct from old.role or new.is_blocked is distinct from old.is_blocked then
    raise exception 'Bu alanı değiştirme yetkiniz yok.';
  end if;
  return new;
end;
$$;
revoke all on function public.profiles_customer_update_guard() from public, anon, authenticated;
drop trigger if exists profiles_customer_update_guard on public.profiles;
create trigger profiles_customer_update_guard
  before update on public.profiles
  for each row execute function public.profiles_customer_update_guard();
