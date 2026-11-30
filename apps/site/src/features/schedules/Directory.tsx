'use client';
import Link from 'next/link';
import { useSearchParams } from 'next/navigation';
import { useEffect, useMemo, useRef, useState } from 'react';
import { directory } from '@/entities/bus/model/timetable';
import { buildSearchIndex, popularStops, search, suggest } from '@/entities/bus/model/search';
import { routeTitle } from '@/entities/bus/model/format';
import { useNow, useSchedules } from './data';
import { DataStatus, LoadState } from './State';
import { routeHref, RouteResult, stopHref, StopResult } from './Rows';

type Mode = 'all' | 'route' | 'stop';
const LABEL: Record<Mode, string> = { all: '버스 번호나 종점 검색', route: '버스 번호 검색', stop: '출발 종점 검색' };
const PLACEHOLDER: Record<Mode, string> = { all: '예: 2번, 횡성, 관설동', route: '예: 2번, 2-1, 횡성', stop: '예: 관설동, 터미널, ㄱㅅㄷ' };

export function Directory({ mode = 'all', onActiveChange }: { mode?: Mode; onActiveChange?: (active: boolean) => void }) {
  const { buses, loading, error, retry, status } = useSchedules();
  const now = useNow();
  const params = useSearchParams();
  const [query, setQuery] = useState(params.get('q') ?? '');
  const [focused, setFocused] = useState(false);
  const input = useRef<HTMLInputElement>(null);
  const dir = useMemo(() => directory(buses), [buses]);
  const index = useMemo(() => buildSearchIndex(dir.routes, dir.stops), [dir]);
  const result = useMemo(() => search(index, query, mode), [index, query, mode]);
  const searching = query.trim().length > 0;
  const active = focused || searching;
  useEffect(() => onActiveChange?.(active), [active, onActiveChange]);
  const change = (value: string) => {
    setQuery(value);
    const url = new URL(window.location.href);
    if (value.trim()) url.searchParams.set('q', value); else url.searchParams.delete('q');
    window.history.replaceState(null, '', url);
  };
  const total = result.routes.length + result.stops.length;
  const home = mode === 'all' && !searching;
  const routes = home ? [] : result.routes;
  const stops = home ? popularStops(index, 4) : result.stops;
  const sections = [
    { key: 'route', title: '노선', count: routes.length, rows: routes.map(r => <RouteResult key={r.name} route={r} />) },
    { key: 'stop', title: home ? '자주 찾는 종점' : '종점', count: stops.length, rows: stops.map(s => <StopResult key={s.name} stop={s} />) },
  ];
  if (result.stopsFirst) sections.reverse();
  const near = !loading && !error && searching && total === 0 ? suggest(index, query) : [];
  return <section className="directory" aria-label="시간표 검색">
    <label htmlFor="schedule-search">{LABEL[mode]}</label>
    <div className="search-field">
      <input ref={input} id="schedule-search" type="search" name="schedule-search" enterKeyHint="search" autoComplete="off" autoCorrect="off" spellCheck={false} placeholder={PLACEHOLDER[mode]} value={query} onChange={e => change(e.target.value)} onFocus={() => setFocused(true)} onBlur={() => setFocused(false)} />
      {query && <button type="button" className="icon-button clear-button" aria-label="검색어 지우기" onMouseDown={e => e.preventDefault()} onClick={() => { change(''); input.current?.focus(); }}><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.4" strokeLinecap="round" aria-hidden="true"><path d="m6 6 12 12M18 6 6 18" /></svg></button>}
    </div>
    {loading ? <LoadState /> : error ? <LoadState error retry={retry} /> : <>
      {searching && total > 0 && <p className="result-count" role="status">{mode === 'all' ? `노선 ${result.routes.length}개 · 종점 ${result.stops.length}개` : mode === 'route' ? `노선 ${result.routes.length}개` : `종점 ${result.stops.length}개`}</p>}
      {total === 0 && searching && <div className="empty-state">
        <p><strong>‘{query.trim()}’</strong>에 맞는 노선이나 종점이 없어요.</p>
        {near.length > 0 && <><h2>혹시 이걸 찾으셨나요?</h2><ul className="chip-list">{near.map(c => <li key={`${c.kind}:${c.name}`}><Link className="chip-link" href={c.kind === 'route' ? routeHref(c.name) : stopHref(c.name)}>{c.kind === 'route' ? routeTitle(c.name) : c.name}</Link></li>)}</ul></>}
        {mode !== 'route' && <><h2>자주 쓰는 종점</h2><ul className="chip-list">{popularStops(index, 4).map(s => <li key={s.name}><Link className="chip-link" href={stopHref(s.name)}>{s.name}</Link></li>)}</ul></>}
      </div>}
      {sections.filter(s => s.count > 0).map(s => <section key={s.key} aria-label={s.title}>
        {(mode === 'all' || home) && <div className="section-heading"><h2>{s.title}{!home && ` · ${s.count}`}</h2></div>}
        <ul className="results-grid">{s.rows}</ul>
      </section>)}
      {home && !active && <nav className="more-links" aria-label="전체 목록"><Link href="/buses">노선 전체 보기 →</Link><Link href="/stops">종점 전체 보기 →</Link></nav>}
      <DataStatus status={status} now={now} onRefresh={retry} />
    </>}
  </section>;
}
