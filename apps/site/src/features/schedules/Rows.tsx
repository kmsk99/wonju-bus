'use client';
import Link from 'next/link';
import { routeEnds, routeTitle } from '@/entities/bus/model/format';
import { RouteEntry, StopEntry } from '@/entities/bus/model/search';
import { FavoriteButton } from './Favorites';

export const routeHref = (name: string) => `/buses/${encodeURIComponent(name)}`;
export const stopHref = (name: string) => `/stops/${encodeURIComponent(name)}`;

export function RouteBadge({ name }: { name: string }) {
  return <span className="route-badge" aria-hidden="true">{name}</span>;
}
export function RouteResult({ route }: { route: RouteEntry }) {
  return <li className="result-card">
    <Link href={routeHref(route.name)} aria-label={`${routeTitle(route.name)} ${routeEnds(route)}`}>
      <RouteBadge name={route.name} /><span className="result-text"><strong>{routeTitle(route.name)}</strong><span>{routeEnds(route)}</span></span>
    </Link>
    <FavoriteButton kind="route" name={route.name} />
  </li>;
}
export function StopResult({ stop }: { stop: StopEntry }) {
  return <li className="result-card">
    <Link href={stopHref(stop.name)}>
      <span className="result-text"><strong>{stop.name}</strong><span>노선 {stop.routeCount}개</span></span>
    </Link>
    <FavoriteButton kind="stop" name={stop.name} />
  </li>;
}
