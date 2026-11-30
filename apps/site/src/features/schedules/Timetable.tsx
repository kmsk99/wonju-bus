'use client';
import Link from 'next/link';
import { useSearchParams } from 'next/navigation';
import { useEffect, useState } from 'react';
import { compareRoutes, directory, routeBuses, routeStops, timetable, TimetableDeparture } from '@/entities/bus/model/timetable';
import { alignTime, dayLabel, groupByHour, isUpcoming, remainingText, routeEnds, routeTitle, shortRemaining, spokenTime, towardLabel } from '@/entities/bus/model/format';
import { DAY_MS, dayStart } from '@/shared/lib/calendar/calendar';
import { useNow, useSchedules } from './data';
import { FavoriteButton, useFavorites } from './Favorites';
import { RouteBadge, routeHref, stopHref } from './Rows';
import { DataStatus, LoadState } from './State';

type Kind = 'route' | 'stop';

/** 방향·날짜는 새로고침과 공유에 남도록 주소(?from=&day=)에 둡니다. */
function writeUrl(patch: { from?: string; day?: 0 | 1 }) {
  const url = new URL(window.location.href);
  if (patch.from !== undefined) url.searchParams.set('from', patch.from);
  if (patch.day !== undefined) { if (patch.day === 1) url.searchParams.set('day', 'tomorrow'); else url.searchParams.delete('day'); }
  window.history.replaceState(null, '', url);
}

function Segment<T extends string | number>({ label, value, options, onChange }: { label: string; value: T; options: { value: T; text: string }[]; onChange: (value: T) => void }) {
  return <div className="segment" role="group" aria-label={label}>{options.map(o => <button type="button" key={String(o.value)} aria-pressed={value === o.value} onClick={() => onChange(o.value)}>{o.text}</button>)}</div>;
}

export function Timetable({ kind, name }: { kind: Kind; name: string }) {
  const { buses, loading, error, retry, status } = useSchedules();
  const now = useNow();
  const params = useSearchParams();
  const favorites = useFavorites();
  const { rememberFrom } = favorites;
  const [fromParam, setFromParam] = useState(params.get('from') ?? '');
  const [day, setDayState] = useState<0 | 1>(params.get('day') === 'tomorrow' ? 1 : 0);
  const [remaining, setRemaining] = useState(true);
  const variants = kind === 'route' ? routeBuses(buses, name) : buses;
  const stops = kind === 'route' ? routeStops(variants) : [];
  const info = variants[0]?.routeInfo;
  const savedFrom = favorites.saved.find(x => x.kind === 'route' && x.name === name)?.from;
  const activeStop = kind === 'stop' ? name : [fromParam, savedFrom].find(x => x && stops.includes(x)) ?? stops[0];
  const known = kind === 'route' ? variants.length > 0 : directory(buses).stops.has(name);
  useEffect(() => { if (kind === 'route' && known && activeStop) rememberFrom(name, activeStop); }, [kind, known, activeStop, name, rememberFrom]);

  const setDay = (value: 0 | 1) => { setDayState(value); writeUrl({ day: value }); };
  const setFrom = (value: string) => { setFromParam(value); writeUrl({ from: value }); };

  const nowMs = now?.getTime() ?? 0;
  const date = new Date(dayStart(now ?? new Date()) + day * DAY_MS);
  const all = timetable(variants, date).filter(x => x.stop === activeStop);
  const upcoming = day === 0 ? all.filter(x => isUpcoming(x.at, nowMs)) : all;
  const visible = day === 0 && remaining ? upcoming : all;
  const next = upcoming[0];
  const follow = upcoming.slice(1, 3);
  // A terminal is a quick route picker: one next departure for each route.
  const perRoute = kind === 'stop' ? visible.filter((x, i) => visible.findIndex(y => y.route === x.route) === i) : visible;
  const connected = kind === 'stop' ? [...(directory(buses).stops.get(name) ?? [])].sort(compareRoutes) : [];
  const detailLink = (route: string) => `${routeHref(route)}?from=${encodeURIComponent(activeStop ?? '')}${day === 1 ? '&day=tomorrow' : ''}`;
  const back = kind === 'route' ? { href: '/buses', text: '노선 목록' } : { href: '/stops', text: '종점 목록' };
  const hasNotes = visible.some(x => x.note);

  const heading = kind === 'route'
    ? <div className="detail-heading">
        <div className="detail-title">{info && <RouteBadge name={name} />}<div><h1>{routeTitle(name)}</h1>{info && <p className="page-description">{routeEnds(info)}</p>}</div></div>
        <FavoriteButton kind="route" name={name} from={activeStop} />
      </div>
    : <div className="detail-heading"><div className="detail-title"><div><h1>{name} 출발</h1></div></div><FavoriteButton kind="stop" name={name} /></div>;

  const dayControls = now && <div className="day-controls">
    <Segment label="출발 날짜" value={day} onChange={setDay} options={[{ value: 0, text: '오늘' }, { value: 1, text: '내일' }]} />
    <p className="day-label">{dayLabel(now, day)}</p>
  </div>;

  const emptyAction = day === 0
    ? <button type="button" className="outline-button" onClick={() => setDay(1)}>내일 시간표 보기</button>
    : <button type="button" className="outline-button" onClick={() => setDay(0)}>오늘 시간표 보기</button>;

  return <div className="schedule-page">
    <Link className="back-link" href={back.href}>← {back.text}</Link>
    {heading}
    {loading || !now ? <LoadState /> : error ? <LoadState error retry={retry} /> : !known ? <div className="empty-state"><p>이 {kind === 'route' ? '노선' : '종점'}의 시간표가 없어요. 목록에서 다시 찾아 주세요.</p><Link className="outline-button" href={back.href}>{back.text} 보기</Link></div> : <>
      {kind === 'route' && <>
        <section className="next-departure" aria-label="다음 출발">
          <p className="next-kicker">{day === 0 ? '다음 출발' : '내일 첫 출발'} · {activeStop}{stops.length > 1 ? ' 출발' : ' 순환'}{next && towardLabel(next.stop, next.destination) && towardLabel(next.stop, next.destination) !== '순환' ? ` · ${towardLabel(next.stop, next.destination)}` : ''}</p>
          {next ? <>
            <p className="next-main"><strong className="next-time">{next.time}</strong>{day === 0 && <span className="next-remaining">{remainingText(next.at, nowMs, next.time)}</span>}</p>
            {follow.length > 0 && <p className="next-follow">이후 {follow.map(x => x.time).join(' · ')}</p>}
            {next.note && <p className="next-note">비고 · {next.note}</p>}
          </> : <><p className="next-empty">{day === 0 ? '오늘 남은 출발이 없어요' : '이 날은 운행하는 시간표가 없어요'}</p>{emptyAction}</>}
        </section>
        {stops.length > 1 && <Segment label="출발 종점" value={activeStop ?? ''} onChange={setFrom} options={stops.map(s => ({ value: s, text: `${s} 출발` }))} />}
      </>}
      {kind === 'stop' && <p className="page-description">노선을 누르면 전체 시간표가 열려요.</p>}
      {dayControls}
      {day === 0 && <label className="remaining-toggle"><input type="checkbox" checked={remaining} onChange={e => setRemaining(e.target.checked)} />남은 출발만 보기</label>}

      <section className="timetable-list" aria-labelledby="list-title">
        <div className="section-heading"><h2 id="list-title">{kind === 'stop' ? (day === 0 && remaining ? '노선별 다음 출발' : '노선별 첫 출발') : '출발 시간표'}</h2>{kind === 'route' && <span>{visible.length}회</span>}</div>
        {!perRoute.length ? <div className="empty-state"><p>표시할 출발이 없어요.</p>{day === 0 && remaining && all.length > 0 ? <button type="button" className="outline-button" onClick={() => setRemaining(false)}>오늘 전체 시간 보기</button> : emptyAction}</div>
          : kind === 'stop' ? <ul className="stop-rows">{perRoute.map(x => <StopRow key={x.route} entry={x} href={detailLink(x.route)} now={nowMs} showRemaining={day === 0} />)}</ul>
          : <div className="hour-groups">{groupByHour(perRoute).map(group => <section key={group.hour} className="hour-group" aria-label={`${group.hour}시`}>
              <h3>{group.hour}시</h3>
              <ul>{group.items.map((x, i) => <TripRow key={`${x.at}:${i}`} entry={x} now={nowMs} past={day === 0 && !isUpcoming(x.at, nowMs)} showRemaining={day === 0} />)}</ul>
            </section>)}</div>}
        {hasNotes && <p className="data-status">비고가 있는 출발은 운행 조건을 함께 확인하세요.</p>}
      </section>

      <DataStatus status={status} now={now} onRefresh={retry} />
      {kind === 'route'
        ? activeStop && <Link className="outline-button" href={`${stopHref(activeStop)}${day === 1 ? '?day=tomorrow' : ''}`}>{activeStop}의 다른 노선 보기</Link>
        : <section aria-labelledby="connected-title"><h2 id="connected-title">이 종점을 지나는 노선</h2><ul className="chip-list">{connected.map(route => <li key={route}><Link className="chip-link" href={detailLink(route)}>{routeTitle(route)}</Link></li>)}</ul></section>}
    </>}
  </div>;
}

function TripRow({ entry, now, past, showRemaining }: { entry: TimetableDeparture; now: number; past: boolean; showRemaining: boolean }) {
  const rest = past ? '지남' : showRemaining ? shortRemaining(entry.at, now, entry.time) : '';
  const label = `${spokenTime(entry.time)} ${entry.stop} 출발${rest ? `, ${rest}` : ''}${entry.note ? `, 비고 ${entry.note}` : ''}`;
  return <li className={`trip${past ? ' is-past' : ''}`} aria-label={label}>
    <span className="trip-time" aria-hidden="true">{alignTime(entry.time)}</span>
    <span className="trip-rest" aria-hidden="true">{rest}</span>
    {entry.note && <span className="trip-note" aria-hidden="true">{entry.note}</span>}
  </li>;
}

function StopRow({ entry, href, now, showRemaining }: { entry: TimetableDeparture; href: string; now: number; showRemaining: boolean }) {
  const toward = towardLabel(entry.stop, entry.destination);
  const rest = showRemaining ? remainingText(entry.at, now, entry.time) : '내일 출발';
  return <li>
    <Link className="stop-row" href={href} aria-label={`${routeTitle(entry.route)} ${spokenTime(entry.time)} ${entry.stop} 출발, ${rest}${toward ? `, ${toward}` : ''}`}>
      <RouteBadge name={entry.route} />
      <span className="stop-row-main"><strong className="trip-time">{alignTime(entry.time)}</strong><span className="trip-rest">{rest}</span></span>
      <span className="stop-row-sub">{[toward, entry.note].filter(Boolean).join(' · ')}</span>
    </Link>
  </li>;
}
