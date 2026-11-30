'use client';
import { useEffect } from 'react';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { ensureCalendar } from '@/shared/lib/calendar/calendar';
import { FavoritesProvider } from '@/features/schedules/Favorites';

export function ClientLayout({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  useEffect(() => {
    // 공휴일 달력을 주기적으로 갱신해 운행일 판정이 오래된 자료에 머물지 않게 합니다.
    const refresh = () => { void ensureCalendar(); };
    refresh();
    const interval = setInterval(refresh, 60000);
    window.addEventListener('focus', refresh);
    return () => { clearInterval(interval); window.removeEventListener('focus', refresh); };
  }, []);
  useEffect(() => {
    document.getElementById('main-content')?.focus({ preventScroll: true });
  }, [pathname]);
  return (
    <FavoritesProvider><div className="site-shell">
      <a href="#main-content" className="skip-link">본문으로 이동</a>
      <header className="site-header">
        <div className="header-inner">
          <Link href="/" className="wordmark">
            <span className="brand-mark" aria-hidden="true">
              <svg viewBox="236 220 552 604" width="22" height="24" focusable="false">
                <path fill="currentColor" d="M256 352a20 20 0 0 1 20 20v80a20 20 0 0 1-40 0v-80a20 20 0 0 1 20-20Zm512 0a20 20 0 0 1 20 20v80a20 20 0 0 1-40 0v-80a20 20 0 0 1 20-20Z" />
                <rect x="344" y="720" width="92" height="104" rx="26" fill="currentColor" />
                <rect x="588" y="720" width="92" height="104" rx="26" fill="currentColor" />
                <rect x="292" y="220" width="440" height="560" rx="84" fill="currentColor" />
                <rect x="338" y="340" width="348" height="230" rx="30" fill="var(--accent)" />
                <path d="M512 455V392M512 455h66" stroke="currentColor" strokeWidth="30" strokeLinecap="round" fill="none" />
                <circle cx="384" cy="664" r="36" fill="var(--accent)" />
                <circle cx="640" cy="664" r="36" fill="var(--accent)" />
              </svg>
            </span>
            <span>원주버스</span>
          </Link>
          <nav aria-label="주 메뉴">
            <Link href="/stops" aria-current={pathname.startsWith('/stops') ? 'page' : undefined}>종점 찾기</Link>
            <Link href="/buses" aria-current={pathname.startsWith('/buses') ? 'page' : undefined}>노선 찾기</Link>
          </nav>
        </div>
      </header>
      <main id="main-content" tabIndex={-1} className="site-main">{children}</main>
      <footer className="site-footer">
        <p>시간표 기준 안내이며 실시간 도착 정보가 아니에요. 도로 사정이나 방학 기간에 따라 실제 출발은 달라질 수 있어요.</p>
        <p>원주시 ITS 시간표를 바탕으로 한 독립 서비스입니다. 공식 앱이 아니에요. 공휴일 자료: <a href="https://github.com/hyunbinseo/holidays-kr">holidays-kr</a></p>
        <nav aria-label="안내" className="footer-links">
          <Link href="/privacy">개인정보처리방침</Link>
          <Link href="/support">지원·문의</Link>
        </nav>
      </footer>
    </div></FavoritesProvider>
  );
}
