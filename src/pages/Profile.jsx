import { useState } from 'react'
import { Link } from 'react-router-dom'
import { supabase } from '../lib/supabase'
import { writeAuditLog } from '../lib/log'
import useAuthStore from '../store/authStore'
import useCartStore from '../store/cartStore'
import Navbar from '../components/Navbar'
import { User, Phone, Mail, Lock, Check, Eye, EyeOff, Download, Trash2, ShieldCheck, AlertTriangle, X } from 'lucide-react'

export default function Profile() {
  const { profile, user, logout } = useAuthStore()
  const clearCart = useCartStore(s => s.clearCart)
  const [tab, setTab] = useState('info')
  const [saving, setSaving] = useState(false)
  const [exporting, setExporting] = useState(false)
  const [deleteModalOpen, setDeleteModalOpen] = useState(false)
  const [deletePassword, setDeletePassword] = useState('')
  const [deleting, setDeleting] = useState(false)
  const [msg, setMsg] = useState(null)
  const [showOld, setShowOld] = useState(false)
  const [showNew, setShowNew] = useState(false)

  const [form, setForm] = useState({
    full_name: profile?.full_name || '',
    phone_number: profile?.phone_number || '',
  })

  const [passForm, setPassForm] = useState({
    current: '',
    newPass: '',
    confirm: '',
  })

  const showMsg = (type, text) => {
    setMsg({ type, text })
    setTimeout(() => setMsg(null), 4000)
  }

  const handleSaveInfo = async (e) => {
    e?.preventDefault()
    setSaving(true)
    const { error } = await supabase
      .from('profiles')
      .update({ full_name: form.full_name, phone_number: form.phone_number })
      .eq('id', user.id)
    setSaving(false)
    if (error) showMsg('error', 'Kaydedilemedi.')
    else {
      useAuthStore.setState({
        profile: { ...profile, full_name: form.full_name, phone_number: form.phone_number },
      })
      showMsg('success', 'Bilgiler güncellendi.')
    }
  }

  const handleChangePassword = async (e) => {
    e?.preventDefault()
    if (passForm.newPass !== passForm.confirm) {
      showMsg('error', 'Yeni şifreler eşleşmiyor.')
      return
    }
    if (passForm.newPass.length < 6) {
      showMsg('error', 'Şifre en az 6 karakter olmalı.')
      return
    }
    setSaving(true)

    const { error: signInError } = await supabase.auth.signInWithPassword({
      email: user.email,
      password: passForm.current,
    })
    if (signInError) {
      showMsg('error', 'Mevcut şifre hatalı.')
      setSaving(false)
      return
    }

    const { error } = await supabase.auth.updateUser({ password: passForm.newPass })
    setSaving(false)
    if (error) showMsg('error', 'Şifre değiştirilemedi.')
    else {
      await writeAuditLog('USER_PASSWORD_CHANGED', 'user', { user_id: user.id })
      showMsg('success', 'Şifre başarıyla değiştirildi.')
      setPassForm({ current: '', newPass: '', confirm: '' })
    }
  }

  // KVKK m.11 & GDPR Art. 20 — Kişisel Verileri JSON Olarak İndirme (DSAR Export)
  const handleExportData = async () => {
    setExporting(true)
    try {
      const [{ data: profileData }, { data: ordersData }] = await Promise.all([
        supabase.from('profiles').select('*').eq('id', user.id).maybeSingle(),
        supabase.from('orders').select('*').eq('user_id', user.id).order('created_at', { ascending: false }),
      ])

      const exportPayload = {
        exported_at: new Date().toISOString(),
        data_controller: 'ESF Yapı ve İnşaat Malzemeleri (Aziziye / Erzurum)',
        legal_basis: '6698 Sayılı KVKK Madde 11 - İlgili Kişi Bilgi Talep Hakkı',
        account: {
          id: user.id,
          email: user.email,
          created_at: user.created_at,
          metadata: user.user_metadata || {},
        },
        profile: profileData || null,
        orders: ordersData || [],
      }

      const blob = new Blob([JSON.stringify(exportPayload, null, 2)], {
        type: 'application/json;charset=utf-8',
      })
      const url = URL.createObjectURL(blob)
      const a = document.createElement('a')
      a.href = url
      a.download = `esf-yapi-kisisel-verilerim-${new Date().toISOString().slice(0, 10)}.json`
      document.body.appendChild(a)
      a.click()
      setTimeout(() => {
        URL.revokeObjectURL(url)
        a.remove()
      }, 200)

      await writeAuditLog('DSAR_DATA_EXPORTED', 'user', { user_id: user.id })
      showMsg('success', 'Kişisel veri dosyanız (JSON) indirildi.')
    } catch (_) {
      showMsg('error', 'Veriler dışa aktarılırken bir hata oluştu.')
    } finally {
      setExporting(false)
    }
  }

  // KVKK m.7 & App Store Guideline 5.1.1(v) — Hesap Silme ve Kriptografik Anonimleştirme
  const handleDeleteAccount = async () => {
    if (!deletePassword) {
      showMsg('error', 'Güvenliğiniz için lütfen mevcut şifrenizi girin.')
      return
    }

    setDeleting(true)
    try {
      // 1. Mevcut şifre doğrulaması
      const { error: authErr } = await supabase.auth.signInWithPassword({
        email: user.email,
        password: deletePassword,
      })
      if (authErr) {
        showMsg('error', 'Şifreniz hatalı, hesap silme işlemi iptal edildi.')
        setDeleting(false)
        return
      }

      // 2. Aktif (bekleyen / hazırlanan) sipariş kontrolü
      const { data: activeOrders } = await supabase
        .from('orders')
        .select('id, status')
        .eq('user_id', user.id)
        .in('status', ['pending', 'processing'])

      if (activeOrders && activeOrders.length > 0) {
        showMsg('error', 'Bekleyen veya hazırlanan aktif siparişiniz varken hesap silinemez. Önce siparişlerim sayfasından iptal edin ya da siparişin tamamlanmasını bekleyin.')
        setDeleting(false)
        setDeleteModalOpen(false)
        return
      }

      // 3. Hesabı sunucuda sil (delete_my_account). Başarısız olursa kullanıcıya
      //    "silindi" denmez: yarım silme hem KVKK hem App Store açısından yanıltıcı olur.
      const { error: rpcError } = await supabase.rpc('delete_my_account')
      if (rpcError) {
        await writeAuditLog('DSAR_ERASURE_FAILED', 'user', { user_id: user.id })
        showMsg('error', rpcError.message?.includes('Aktif sipari')
          ? rpcError.message
          : 'Hesabınız şu an silinemedi. Lütfen daha sonra tekrar deneyin veya esfyapi@hotmail.com adresine yazın.')
        setDeleting(false)
        return
      }

      // 4. Silme kaydını (kimliksiz) delete_my_account fonksiyonu kendisi yazar.

      clearCart()
      localStorage.removeItem('esf-cart')
      setDeleteModalOpen(false)
      await logout()
    } catch (_) {
      showMsg('error', 'Hesap silme işlemi sırasında bir hata oluştu.')
      setDeleting(false)
    }
  }

  return (
    <div className="min-h-screen bg-slate-50">
      <Navbar />

      {/* Hesap Silme Onay Modalı */}
      {deleteModalOpen && (
        <div className="fixed inset-0 bg-black/60 z-[70] flex items-center justify-center p-4 backdrop-blur-xs">
          <div className="bg-white rounded-2xl shadow-2xl w-full max-w-md p-6">
            <div className="flex items-start justify-between gap-3 mb-4">
              <div className="flex items-center gap-3">
                <div className="w-11 h-11 bg-red-50 rounded-xl flex items-center justify-center text-red-500 flex-shrink-0">
                  <AlertTriangle size={22} />
                </div>
                <div>
                  <h3 className="font-bold text-slate-900 text-base">Hesabımı Kalıcı Olarak Sil</h3>
                  <p className="text-xs text-slate-500">Bu işlem geri alınamaz</p>
                </div>
              </div>
              <button
                onClick={() => { setDeleteModalOpen(false); setDeletePassword('') }}
                className="text-slate-400 hover:text-slate-600 p-1 rounded-lg"
              >
                <X size={18} />
              </button>
            </div>

            <div className="bg-amber-50 border border-amber-200 rounded-xl p-3.5 text-xs text-amber-900 leading-relaxed mb-4">
              <strong>Yasal Bilgilendirme (KVKK m. 7 & VUK/TTK):</strong> Onayladığınızda üyelik giriş hesabınız, ad-soyad ve telefon bilgileriniz derhal silinir/anonimleştirilir. Geçmişte tamamlanmış siparişlerinize ait mali/muhasebe kayıtları ise Vergi Usul Kanunu ve Türk Ticaret Kanunu gereği kimliğinizden arındırılmış şekilde yasal saklama süresince korunur.
            </div>

            <div className="mb-5">
              <label className="text-xs font-semibold text-slate-600 uppercase tracking-wide mb-1.5 block">
                Onaylamak İçin Mevcut Şifreniz
              </label>
              <input
                type="password"
                value={deletePassword}
                onChange={e => setDeletePassword(e.target.value)}
                placeholder="••••••••"
                className="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm focus:outline-none focus:ring-2 focus:ring-red-500"
              />
            </div>

            <div className="flex gap-2.5">
              <button
                type="button"
                onClick={() => { setDeleteModalOpen(false); setDeletePassword('') }}
                disabled={deleting}
                className="flex-1 py-2.5 rounded-xl border border-slate-200 text-slate-600 text-xs font-semibold hover:bg-slate-50 transition"
              >
                Vazgeç
              </button>
              <button
                type="button"
                onClick={handleDeleteAccount}
                disabled={deleting || !deletePassword}
                className="flex-1 py-2.5 rounded-xl bg-red-600 hover:bg-red-700 text-white text-xs font-bold transition disabled:opacity-50 flex items-center justify-center gap-1.5"
              >
                {deleting ? (
                  <span className="w-4 h-4 border-2 border-white/40 border-t-white rounded-full animate-spin" />
                ) : (
                  <><Trash2 size={14} /> Hesabımı Sil</>
                )}
              </button>
            </div>
          </div>
        </div>
      )}

      <div className="max-w-xl mx-auto px-6 py-10">

        {/* Avatar */}
        <div className="flex items-center gap-4 mb-8">
          <div className="w-16 h-16 bg-blue-600 rounded-2xl flex items-center justify-center text-white font-black text-2xl shadow-lg">
            {(profile?.full_name || 'K')[0].toUpperCase()}
          </div>
          <div>
            <h1 className="text-xl font-bold text-slate-900">{profile?.full_name || 'Kullanıcı'}</h1>
            <p className="text-sm text-slate-400">{user?.email}</p>
          </div>
        </div>

        {/* Tabs */}
        <div className="flex gap-1 bg-white border border-slate-200 rounded-xl p-1 mb-6">
          <button onClick={() => setTab('info')}
            className={`flex-1 py-2 rounded-lg text-xs sm:text-sm font-semibold transition ${tab === 'info' ? 'bg-blue-600 text-white' : 'text-slate-500 hover:text-slate-700'}`}>
            Bilgilerim
          </button>
          <button onClick={() => setTab('password')}
            className={`flex-1 py-2 rounded-lg text-xs sm:text-sm font-semibold transition ${tab === 'password' ? 'bg-blue-600 text-white' : 'text-slate-500 hover:text-slate-700'}`}>
            Şifre Değiştir
          </button>
          <button onClick={() => setTab('privacy')}
            className={`flex-1 py-2 rounded-lg text-xs sm:text-sm font-semibold transition ${tab === 'privacy' ? 'bg-blue-600 text-white' : 'text-slate-500 hover:text-slate-700'}`}>
            Verilerim & KVKK
          </button>
        </div>

        {/* Mesaj */}
        {msg && (
          <div className={`px-4 py-3 rounded-xl text-sm font-medium mb-5 flex items-center gap-2
            ${msg.type === 'success' ? 'bg-green-50 text-green-700 border border-green-100' : 'bg-red-50 text-red-600 border border-red-100'}`}>
            {msg.type === 'success' ? <Check size={15} /> : '⚠'} {msg.text}
          </div>
        )}

        <div className="bg-white rounded-2xl border border-slate-100 shadow-sm p-6">
          {tab === 'info' ? (
            <form onSubmit={handleSaveInfo} className="flex flex-col gap-4">
              <div>
                <label className="text-xs font-semibold text-gray-500 uppercase tracking-wide mb-1.5 block">Ad Soyad</label>
                <div className="relative">
                  <User size={15} className="absolute left-3 top-1/2 -translate-y-1/2 text-gray-400" />
                  <input name="full_name" value={form.full_name} onChange={e => setForm({...form, full_name: e.target.value})}
                    className="w-full border border-gray-200 rounded-xl pl-9 pr-4 py-3 text-sm focus:outline-none focus:ring-2 focus:ring-blue-500 transition" />
                </div>
              </div>
              <div>
                <label className="text-xs font-semibold text-gray-500 uppercase tracking-wide mb-1.5 block">Telefon</label>
                <div className="relative">
                  <Phone size={15} className="absolute left-3 top-1/2 -translate-y-1/2 text-gray-400" />
                  <input name="phone" value={form.phone_number} onChange={e => setForm({...form, phone_number: e.target.value})}
                    className="w-full border border-gray-200 rounded-xl pl-9 pr-4 py-3 text-sm focus:outline-none focus:ring-2 focus:ring-blue-500 transition" />
                </div>
              </div>
              <div>
                <label className="text-xs font-semibold text-gray-500 uppercase tracking-wide mb-1.5 block">Email</label>
                <div className="relative">
                  <Mail size={15} className="absolute left-3 top-1/2 -translate-y-1/2 text-gray-400" />
                  <input value={user?.email} disabled
                    className="w-full border border-gray-200 rounded-xl pl-9 pr-4 py-3 text-sm bg-gray-50 text-gray-400 cursor-not-allowed" />
                </div>
              </div>
              <p className="text-[11px] text-slate-400">
                Bilgileriniz <Link to="/kvkk" className="text-blue-600 underline">KVKK Aydınlatma Metni</Link> kapsamında işlenmektedir.
              </p>
              <button type="submit" disabled={saving}
                className="w-full bg-blue-600 hover:bg-blue-700 text-white py-3 rounded-xl font-semibold text-sm transition disabled:opacity-50 mt-1">
                {saving ? 'Kaydediliyor...' : 'Kaydet'}
              </button>
            </form>
          ) : tab === 'password' ? (
            <form onSubmit={handleChangePassword} className="flex flex-col gap-4">
              <div>
                <label className="text-xs font-semibold text-gray-500 uppercase tracking-wide mb-1.5 block">Mevcut Şifre</label>
                <div className="relative">
                  <Lock size={15} className="absolute left-3 top-1/2 -translate-y-1/2 text-gray-400" />
                  <input type={showOld ? 'text' : 'password'} name="current_password" value={passForm.current}
                    onChange={e => setPassForm({...passForm, current: e.target.value})}
                    className="w-full border border-gray-200 rounded-xl pl-9 pr-10 py-3 text-sm focus:outline-none focus:ring-2 focus:ring-blue-500 transition"
                    placeholder="••••••••" />
                  <button type="button" onClick={() => setShowOld(!showOld)}
                    className="absolute right-3 top-1/2 -translate-y-1/2 text-gray-400">
                    {showOld ? <EyeOff size={15} /> : <Eye size={15} />}
                  </button>
                </div>
              </div>
              <div>
                <label className="text-xs font-semibold text-gray-500 uppercase tracking-wide mb-1.5 block">Yeni Şifre</label>
                <div className="relative">
                  <Lock size={15} className="absolute left-3 top-1/2 -translate-y-1/2 text-gray-400" />
                  <input type={showNew ? 'text' : 'password'} name="new_password" value={passForm.newPass}
                    onChange={e => setPassForm({...passForm, newPass: e.target.value})}
                    className="w-full border border-gray-200 rounded-xl pl-9 pr-10 py-3 text-sm focus:outline-none focus:ring-2 focus:ring-blue-500 transition"
                    placeholder="En az 6 karakter" />
                  <button type="button" onClick={() => setShowNew(!showNew)}
                    className="absolute right-3 top-1/2 -translate-y-1/2 text-gray-400">
                    {showNew ? <EyeOff size={15} /> : <Eye size={15} />}
                  </button>
                </div>
              </div>
              <div>
                <label className="text-xs font-semibold text-gray-500 uppercase tracking-wide mb-1.5 block">Yeni Şifre Tekrar</label>
                <div className="relative">
                  <Lock size={15} className="absolute left-3 top-1/2 -translate-y-1/2 text-gray-400" />
                  <input type="password" name="confirm_password" value={passForm.confirm}
                    onChange={e => setPassForm({...passForm, confirm: e.target.value})}
                    className="w-full border border-gray-200 rounded-xl pl-9 pr-4 py-3 text-sm focus:outline-none focus:ring-2 focus:ring-blue-500 transition"
                    placeholder="••••••••" />
                </div>
              </div>
              <p className="text-[11px] text-slate-400">
                Hesap güvenliğiniz <Link to="/gizlilik-politikasi" className="text-blue-600 underline">Gizlilik Politikası</Link> kapsamındadır.
              </p>
              <button type="submit" disabled={saving}
                className="w-full bg-blue-600 hover:bg-blue-700 text-white py-3 rounded-xl font-semibold text-sm transition disabled:opacity-50 mt-1">
                {saving ? 'Değiştiriliyor...' : 'Şifreyi Değiştir'}
              </button>
            </form>
          ) : (
            <div className="flex flex-col gap-5">
              <div className="bg-blue-50/70 border border-blue-100 rounded-2xl p-4 flex items-start gap-3">
                <ShieldCheck size={20} className="text-blue-600 flex-shrink-0 mt-0.5" />
                <div className="text-xs text-slate-700 leading-relaxed">
                  <p className="font-bold text-slate-900 mb-1">6698 Sayılı KVKK Kapsamındaki Haklarınız</p>
                  Hesabınıza ait tüm kişisel verilerin bir kopyasını indirebilir veya dilediğiniz zaman hesabınızı kapatarak kişisel verilerinizin silinmesini/anonimleştirilmesini sağlayabilirsiniz.
                </div>
              </div>

              {/* Veri İndirme (Taşınabilirlik) */}
              <div className="border border-slate-100 rounded-2xl p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                <div>
                  <h3 className="font-bold text-slate-900 text-sm mb-0.5">Kişisel Verilerimi İndir (JSON)</h3>
                  <p className="text-xs text-slate-500 leading-relaxed">
                    Profil bilgileriniz ve sipariş geçmişinizin tamamını makinede okunabilir JSON formatında cihazınıza indirir.
                  </p>
                </div>
                <button
                  type="button"
                  onClick={handleExportData}
                  disabled={exporting}
                  className="inline-flex items-center justify-center gap-2 bg-slate-900 hover:bg-slate-800 text-white text-xs font-bold px-4 py-2.5 rounded-xl transition flex-shrink-0 disabled:opacity-50"
                >
                  <Download size={14} />
                  {exporting ? 'Hazırlanıyor...' : 'Verilerimi İndir'}
                </button>
              </div>

              {/* Hesap Silme */}
              <div className="border border-red-100 bg-red-50/30 rounded-2xl p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                <div>
                  <h3 className="font-bold text-red-700 text-sm mb-0.5">Hesabımı Kapat ve Verilerimi Sil</h3>
                  <p className="text-xs text-slate-500 leading-relaxed">
                    Üyelik hesabınızı kalıcı olarak kapatır; kimlik ve iletişim verilerinizi sistemden siler/anonimleştirir.
                  </p>
                </div>
                <button
                  type="button"
                  onClick={() => setDeleteModalOpen(true)}
                  className="inline-flex items-center justify-center gap-2 bg-red-600 hover:bg-red-700 text-white text-xs font-bold px-4 py-2.5 rounded-xl transition flex-shrink-0"
                >
                  <Trash2 size={14} /> Hesabımı Sil
                </button>
              </div>

              <div className="text-xs text-slate-400 pt-1 flex flex-wrap gap-3">
                <Link to="/kvkk" className="text-blue-600 hover:underline font-medium">KVKK Aydınlatma Metni →</Link>
                <Link to="/gizlilik-politikasi" className="text-blue-600 hover:underline font-medium">Gizlilik ve Çerez Politikası →</Link>
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  )
}
