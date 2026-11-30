import Link from 'next/link';

export const metadata = { title: '페이지를 찾을 수 없어요 · 원주버스' };
export default function NotFound() {
  return <div className="schedule-page">
    <h1>찾을 수 없는 페이지예요</h1>
    <p className="page-description">주소가 바뀌었거나 없는 노선·종점일 수 있어요. 목록에서 다시 찾아 보세요.</p>
    <div className="chip-list"><Link className="outline-button" href="/">홈으로</Link><Link className="outline-button" href="/buses">노선 찾기</Link><Link className="outline-button" href="/stops">종점 찾기</Link></div>
  </div>;
}
