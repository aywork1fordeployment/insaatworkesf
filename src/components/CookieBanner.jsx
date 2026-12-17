import { useState, useEffect } from 'react'
import { Link } from 'react-router-dom'
import { Cookie, X } from 'lucide-react'

export default function CookieBanner({ onOpenPolicy }) {
  const [show, setShow] = useState(false)

  useEffect(() => {
    const consent = localStorage.getItem('esf_cookie_consent')
    if (!consent) {
      const timer = setTimeout(() => setShow(true), 600)
      return () => clearTimeout(timer)
    }
  }, [])

  const handleEssentialOnly = () => {
    localStorage.setItem('esf_cookie_consent', 'essential_only')
    setShow(false)
  }

  if (!show) return null

  return (
    <aside
      aria-label="Çerez bilgilendirmesi"
      className="fixed bottom-4 left-4 right-4 sm:left-auto sm:right-6 sm:max-w-md bg-slate-900/95 text-white p-4 sm:p-5 rounded-2xl shadow-2xl border border-white/10 z-50 backdrop-blur-md animate-in slide-in-from-bottom-5 duration-300">
      <div className="flex items-start gap-3">
        <div className="w-9 h-9 bg-blue-500/20 border border-blue-400/30 rounded-xl flex items-center justify-center flex-shrink-0 text-blue-400 mt-0.5">
          <Cookie size={18} />
        </div>
        <div className="flex-1 min-w-0">
          <p className="font-bold text-xs sm:text-sm text-white mb-1">
            Zorunlu Çerez ve KVKK Bilgilendirmesi
          </p>
          <p className="text-slate-300 text-xs leading-relaxed mb-3">
            Sitemizde reklam, analitik veya üçüncü taraf takip çerezi <strong>kullanılmamaktadır</strong>; yalnızca sepet ve güvenli oturum için zorunlu teknik depolama kullanılır. Detaylar için{' '}
            <Link
              to="/kvkk"
              className="text-blue-400 hover:text-blue-300 underline font-semibold transition"
            >
              Aydınlatma Metni
            </Link>{' '}
            ve{' '}
            <button
              type="button"
              onClick={onOpenPolicy}
              className="text-blue-400 hover:text-blue-300 underline font-semibold transition"
            >
              Çerez Politikası
            </button>
            'nı inceleyebilirsiniz.
          </p>
          <div className="flex items-center gap-2">
            <button
              onClick={handleEssentialOnly}
              className="flex-1 bg-blue-600 hover:bg-blue-500 text-white text-xs font-bold px-3.5 py-2 rounded-xl transition shadow-lg shadow-blue-900/50"
            >
              Anladım (Yalnızca Zorunlu)
            </button>
            <button
              onClick={handleEssentialOnly}
              className="flex-1 bg-white/10 hover:bg-white/15 border border-white/15 text-slate-200 text-xs font-bold px-3.5 py-2 rounded-xl transition"
            >
              Kapat
            </button>
          </div>
        </div>
        <button
          onClick={handleEssentialOnly}
          className="text-slate-400 hover:text-white p-1 rounded-lg hover:bg-white/10 transition flex-shrink-0"
          aria-label="Kapat"
        >
          <X size={15} />
        </button>
      </div>
    </aside>
  )
}
