import { supabase } from './supabase'

// Hassas verileri (telefon, e-posta, TCKN) loglara yazmadan önce maskeler (KVKK m.4/2-ç Veri Minimizasyonu)
export const maskPII = (text = '') =>
  String(text)
    .replace(/\b[1-9][0-9]{10}\b/g, '[REDACTED_TCKN]')
    .replace(/([a-zA-Z0-9._%+-]{1,2})[a-zA-Z0-9._%+-]*@([a-zA-Z0-9.-]+\.[a-zA-Z]{2,})/g, '$1***@$2')
    .replace(/(?:\+90|0)?\s?5\d{2}[\s-]?\d{3}[\s-]?\d{2}[\s-]?\d{2}/g, '[REDACTED_PHONE]')

export const writeLog = async (order_id, action, note) => {
  await supabase.from('order_logs').insert({ order_id, action, note })
}

// KVKK m.12 & 5651 uyumlu değişmez güvenlik ve ilgili kişi (DSAR) denetim kaydı (audit_logs)
export const writeAuditLog = async (action, resource_type = 'user', metadata = {}) => {
  try {
    const { data: { session } } = await supabase.auth.getSession()
    const actor_id = session?.user?.id || null
    const safeMeta = JSON.parse(maskPII(JSON.stringify(metadata || {})))
    const { error } = await supabase.from('audit_logs').insert({
      actor_id,
      action,
      resource_type,
      metadata: safeMeta,
    })
    // audit_logs tablosu henüz SQL ile oluşturulmadıysa order_logs üzerinden yedek denetim izi bırak
    if (error) {
      await supabase.from('order_logs').insert({
        order_id: null,
        action,
        note: maskPII(`${resource_type}: ${JSON.stringify(metadata || {})}`),
      })
    }
  } catch (_) {
    // Denetim kaydı hatası ana kullanıcı akışını kırmamalı
  }
}
