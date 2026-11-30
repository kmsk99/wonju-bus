'use client';
import { useEffect, useState } from 'react';
import { scheduleStatus } from '@/entities/bus/api/loadBusData';
import { isStale, koreaMonthDay } from '@/entities/bus/model/format';

export function LoadState({ error = false, retry }: { error?: boolean; retry?: () => void }) {
  return <div className="empty-state" role={error ? 'alert' : 'status'}><p>{error ? '시간표를 불러오지 못했어요. 인터넷 연결을 확인하고 다시 시도하세요.' : '시간표를 불러오고 있어요…'}</p>{retry && <button className="outline-button" onClick={retry}>다시 시도</button>}</div>;
}

/** 데이터 상태 한 줄: 아이콘 + 확인일(+ 출처), 10일 넘게 확인이 없으면 문구로 경고. */
export function DataStatus({ status, now, onRefresh }: { status: ReturnType<typeof scheduleStatus>; now: Date | null; onRefresh?: () => void }) {
  const [offline, setOffline] = useState(false);
  useEffect(() => {
    const update = () => setOffline(!navigator.onLine); update();
    window.addEventListener('online', update); window.addEventListener('offline', update);
    return () => { window.removeEventListener('online', update); window.removeEventListener('offline', update); };
  }, []);
  const stale = !!now && isStale(status.checkedAt, now);
  const source = status.source === 'online' ? '' : status.source === 'cached' ? ' · 저장된 시간표(온라인 갱신 실패)' : ' · 내장 시간표(온라인 갱신 실패)';
  const text = stale
    ? `시간표 확인이 늦어지고 있어요(마지막 확인 ${koreaMonthDay(status.checkedAt!, 'slash')})`
    : status.checkedAt ? `${koreaMonthDay(status.checkedAt, 'korean')} 확인` : '확인일 알 수 없음';
  return <div className={`data-status status-row${stale ? ' is-stale' : ''}`}>
    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">{stale ? <><path d="M12 3 2 20h20Z" /><path d="M12 10v4M12 17.5v.01" /></> : <><circle cx="12" cy="12" r="9" /><path d="m8 12.5 3 3 5-6" /></>}</svg>
    <span role="status">{offline && '인터넷 연결 없음 · '}{text}{source}</span>
    {onRefresh && <button type="button" className="icon-button" aria-label="시간표 새로고침" onClick={onRefresh}><svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true"><path d="M20 12a8 8 0 1 1-2.3-5.7M20 4v5h-5" /></svg></button>}
  </div>;
}
