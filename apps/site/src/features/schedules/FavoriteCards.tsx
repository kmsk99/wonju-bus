'use client';
import Link from 'next/link';
import { DAY_MS, dayStart } from '@/shared/lib/calendar/calendar';
import { directory, routeBuses, routeStops, timetable, TimetableDeparture } from '@/entities/bus/model/timetable';
import { alignTime, isUpcoming, remainingText, routeTitle, spokenTime, towardLabel } from '@/entities/bus/model/format';
import { BusData } from '@/entities/bus/model/types';
import { useNow, useSchedules } from './data';
import { FavoriteButton, Saved, useFavorites } from './Favorites';
import { RouteBadge, routeHref, stopHref } from './Rows';

const query = (from?: string) => (from ? `?from=${encodeURIComponent(from)}` : '');

function RouteCard({ saved, buses, now }: { saved: Saved; buses: BusData[]; now: Date }) {
  const variants = routeBuses(buses, saved.name);
  const stops = routeStops(variants);
  const from = saved.from && stops.includes(saved.from) ? saved.from : stops[0];
  const today = timetable(variants, now).filter(x => x.stop === from && isUpcoming(x.at, now.getTime()));
  const first = today[0];
  const tomorrow = first ? undefined : timetable(variants, new Date(dayStart(now) + DAY_MS)).find(x => x.stop === from);
  const href = `${routeHref(saved.name)}${query(from)}`;
  const toward = first && towardLabel(first.stop, first.destination);
  return <li className="fav-card">
    <div className="fav-head">
      <Link href={href} className="fav-title"><RouteBadge name={saved.name} /><span><strong>{routeTitle(saved.name)}</strong><span>{from} 출발{toward ? ` · ${toward}` : ''}</span></span></Link>
      <FavoriteButton kind="route" name={saved.name} from={from} />
    </div>
    <Link href={href} className="fav-body" aria-label={first ? `${spokenTime(first.time)} ${from} 출발, ${remainingText(first.at, now.getTime(), first.time)}` : undefined}>
      {first ? <>
        <strong className="fav-time">{first.time}</strong><span className="fav-remaining">{remainingText(first.at, now.getTime(), first.time)}</span>
        {today.length > 1 && <span className="fav-more">다음 {today.slice(1, 3).map(x => x.time).join(' · ')}</span>}
      </> : <span className="fav-empty">오늘 남은 출발이 없어요{tomorrow ? ` · 내일 첫 출발 ${tomorrow.time}` : ''}</span>}
    </Link>
  </li>;
}

function StopCard({ saved, buses, now }: { saved: Saved; buses: BusData[]; now: Date }) {
  const upcoming = timetable(buses, now).filter(x => x.stop === saved.name && isUpcoming(x.at, now.getTime()));
  const rows: TimetableDeparture[] = upcoming.filter((x, i) => upcoming.findIndex(y => y.route === x.route) === i).slice(0, 3);
  return <li className="fav-card">
    <div className="fav-head">
      <Link href={stopHref(saved.name)} className="fav-title"><span><strong>{saved.name}</strong><span>출발 · 가장 빠른 다음 출발</span></span></Link>
      <FavoriteButton kind="stop" name={saved.name} />
    </div>
    {rows.length === 0 ? <Link href={stopHref(saved.name)} className="fav-body"><span className="fav-empty">오늘 남은 출발이 없어요</span></Link> : <ul className="fav-rows">{rows.map(x => <li key={x.route}>
      <Link href={`${routeHref(x.route)}${query(saved.name)}`} aria-label={`${routeTitle(x.route)} ${spokenTime(x.time)} 출발, ${remainingText(x.at, now.getTime(), x.time)}`}>
        <RouteBadge name={x.route} /><strong className="fav-time">{alignTime(x.time)}</strong><span className="fav-remaining">{remainingText(x.at, now.getTime(), x.time)}</span>
      </Link>
    </li>)}</ul>}
  </li>;
}

export function FavoriteCards() {
  const { saved, loaded } = useFavorites();
  const { buses, loading, error } = useSchedules();
  const now = useNow();
  if (!loaded || saved.length === 0 || error) return null;
  if (loading || !now) return <section aria-label="즐겨찾기" aria-busy="true"><ul className="fav-list">{saved.map(x => <li key={`${x.kind}:${x.name}`} className="fav-card fav-skeleton" />)}</ul></section>;
  const { routes, stops } = directory(buses);
  const available = saved.filter(x => (x.kind === 'route' ? routes.has(x.name) : stops.has(x.name)));
  if (!available.length) return null;
  return <section aria-labelledby="favorites-title">
    <h2 id="favorites-title" className="visually-hidden">즐겨찾기 다음 출발</h2>
    <ul className="fav-list">{available.map(x => x.kind === 'route' ? <RouteCard key={`r:${x.name}`} saved={x} buses={buses} now={now} /> : <StopCard key={`s:${x.name}`} saved={x} buses={buses} now={now} />)}</ul>
  </section>;
}
