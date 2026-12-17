import { useState } from 'react'
import Navbar from '../components/Navbar'
import { MapPin, Phone, Mail, Clock, MessageSquare, ShieldCheck } from 'lucide-react'

export default function Contact() {
  const [mapLoaded, setMapLoaded] = useState(false)

  return (
    <div className="min-h-screen bg-slate-50">
      <Navbar />

      <section className="bg-gradient-to-br from-blue-950 via-blue-900 to-slate-900 relative overflow-hidden">
        <div className="absolute inset-0 opacity-[0.04]"
          style={{ backgroundImage: 'radial-gradient(circle, white 1px, transparent 1px)', backgroundSize: '32px 32px' }} />
        <div className="absolute -top-32 -right-32 w-96 h-96 bg-blue-500/10 rounded-full blur-3xl" />
        <div className="max-w-4xl mx-auto px-6 py-20 md:py-28 relative z-10 text-center">
          <div className="inline-flex items-center gap-2 bg-blue-500/20 border border-blue-400/30 text-blue-300 text-xs font-bold px-4 py-2 rounded-full mb-6 uppercase tracking-widest">
            <MessageSquare size={11} /> İletişim
          </div>
          <h1 className="text-4xl sm:text-5xl md:text-6xl font-bold text-white leading-[1.1] mb-6 tracking-tight">
            Bize Ulaşın
          </h1>
          <p className="text-blue-200/70 text-base sm:text-lg max-w-xl mx-auto leading-relaxed">
            Sorularınız, siparişleriniz veya teknik danışmanlık için aşağıdaki kanallardan bize ulaşabilirsiniz.
          </p>
        </div>
      </section>

      <section className="max-w-4xl mx-auto px-6 py-16">

        {/* İletişim kartları */}
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-5 mb-10">
          {[
            {
              icon: MapPin,
              title: 'Adres',
              lines: ['Ilıca, Hoca Ahmet Yesevi Mah. No:19/B', 'Aziziye / Erzurum'],
              color: 'bg-blue-600',
              href: 'https://www.google.com/maps/dir/39.9133681,41.1900991/ESF+YAPI+VE+%C4%B0N%C5%9EAAT+MALZEMELER%C4%B0,+Il%C4%B1ca,+hoca+ahmet+yesevi+mahallesi+:no19%2FB,+25700+Aziziye%2FErzurum/@39.9309831,41.1267568,14z',
              cta: 'Yol Tarifi Al'
            },
            {
              icon: Phone,
              title: 'WhatsApp',
              lines: ['Hızlı iletişim için WhatsApp\'tan yazın'],
              color: 'bg-green-500',
              href: 'https://wa.me/905323581792',
              cta: 'WhatsApp\'tan Yaz'
            },
            {
              icon: Mail,
              title: 'E-posta',
              lines: ['esfyapi@hotmail.com'],
              color: 'bg-indigo-600',
              href: 'mailto:esfyapi@hotmail.com',
              cta: 'Mail Gönder'
            },
            {
              icon: Clock,
              title: 'Çalışma Saatleri',
              lines: ['Pazartesi – Cumartesi', '08:00 – 18:00'],
              color: 'bg-slate-700',
              href: null,
              cta: null
            },
          ].map(({ icon: Icon, title, lines, color, href, cta }) => (
            <div key={title} className="bg-white rounded-2xl border border-slate-100 p-6 shadow-sm flex items-start gap-4">
              <div className={`w-12 h-12 ${color} rounded-xl flex items-center justify-center flex-shrink-0 shadow-md`}>
                <Icon size={20} className="text-white" />
              </div>
              <div className="flex-1 min-w-0">
                <p className="font-bold text-slate-900 text-base mb-1">{title}</p>
                {lines.map((line, i) => (
                  <p key={i} className="text-slate-500 text-sm">{line}</p>
                ))}
                {href && cta && (
                  <a href={href} target={href.startsWith('http') ? '_blank' : undefined}
                    rel="noopener noreferrer"
                    className="inline-flex items-center gap-1 text-xs text-blue-600 font-semibold mt-2 hover:underline">
                    {cta} →
                  </a>
                )}
              </div>
            </div>
          ))}
        </div>

        {/* Harita — KVKK Uyumlu Tıklamalı Yükleme (Click-to-Load) */}
        <div className="bg-white rounded-2xl border border-slate-100 shadow-sm overflow-hidden mb-10">
          <div className="px-6 py-4 border-b border-slate-100 flex items-center gap-3">
            <div className="w-9 h-9 bg-blue-600 rounded-xl flex items-center justify-center flex-shrink-0">
              <MapPin size={16} className="text-white" />
            </div>
            <div>
              <p className="font-bold text-slate-900 text-sm">ESF Yapı ve İnşaat Malzemeleri</p>
              <p className="text-slate-400 text-xs">Hoca Ahmet Yesevi Mah. No:19/B, 25700 Aziziye / Erzurum</p>
            </div>
            <a href="https://www.google.com/maps/dir/39.9133681,41.1900991/ESF+YAPI+VE+%C4%B0N%C5%9EAAT+MALZEMELER%C4%B0,+Il%C4%B1ca,+hoca+ahmet+yesevi+mahallesi+:no19%2FB,+25700+Aziziye%2FErzurum/@39.9309831,41.1267568,14z"
              target="_blank" rel="noopener noreferrer"
              className="ml-auto text-xs text-blue-600 font-semibold bg-blue-50 hover:bg-blue-100 px-3 py-1.5 rounded-lg transition flex-shrink-0">
              Yol Tarifi →
            </a>
          </div>
          <div style={{ height: '380px' }} className="relative bg-slate-100">
            {mapLoaded ? (
              <iframe
                src="https://maps.google.com/maps?q=39.9485217,41.1041799&z=16&output=embed"
                width="100%"
                height="100%"
                style={{ border: 0 }}
                loading="lazy"
                title="ESF Yapı ve İnşaat"
                allowFullScreen
              />
            ) : (
              <div className="w-full h-full flex flex-col items-center justify-center p-6 text-center bg-gradient-to-br from-slate-50 to-blue-50/60">
                <div className="w-14 h-14 bg-blue-600/10 border border-blue-600/20 rounded-2xl flex items-center justify-center mb-4 text-blue-600">
                  <MapPin size={26} />
                </div>
                <p className="font-bold text-slate-900 text-base mb-1.5">Etkileşimli Harita Önizlemesi</p>
                <p className="text-xs text-slate-500 max-w-md leading-relaxed mb-5">
                  6698 sayılı KVKK kapsamında IP adresinizin izniniz olmadan yurt dışındaki Google Haritalar sunucularına aktarılmaması için harita varsayılan olarak gizlenmiştir.
                </p>
                <div className="flex flex-wrap items-center justify-center gap-3">
                  <button
                    type="button"
                    onClick={() => setMapLoaded(true)}
                    className="inline-flex items-center gap-2 bg-blue-600 hover:bg-blue-700 text-white text-xs font-bold px-5 py-3 rounded-xl transition shadow-md shadow-blue-200"
                  >
                    <ShieldCheck size={15} /> Haritayı Yükle (Google Maps)
                  </button>
                  <a
                    href="https://www.google.com/maps/dir/39.9133681,41.1900991/ESF+YAPI+VE+%C4%B0N%C5%9EAAT+MALZEMELER%C4%B0,+Il%C4%B1ca,+hoca+ahmet+yesevi+mahallesi+:no19%2FB,+25700+Aziziye%2FErzurum/@39.9309831,41.1267568,14z"
                    target="_blank"
                    rel="noopener noreferrer"
                    className="inline-flex items-center gap-1.5 bg-white hover:bg-slate-50 text-slate-700 border border-slate-200 text-xs font-semibold px-4 py-3 rounded-xl transition"
                  >
                    Yeni Sekmede Yol Tarifi Al ↗
                  </a>
                </div>
              </div>
            )}
          </div>
        </div>

        {/* Permolit linki */}
        <div className="bg-gradient-to-r from-blue-600 to-blue-700 rounded-2xl p-10 text-center shadow-xl shadow-blue-200">
          <h2 className="font-bold text-white text-3xl mb-3">Permolit Boya Resmî Sitesi</h2>
          <p className="text-blue-200 text-base mb-7">Ürün kataloğu ve teknik bilgiler için Permolit'in resmî sitesini ziyaret edin.</p>
          <a href="https://www.permolitboya.com.tr/" target="_blank" rel="noopener noreferrer"
            className="inline-flex items-center gap-2 bg-white hover:bg-blue-50 text-blue-700 px-7 py-3.5 rounded-xl font-bold text-sm transition shadow-md">
            permolitboya.com.tr ↗
          </a>
        </div>
      </section>
    </div>
  )
}
