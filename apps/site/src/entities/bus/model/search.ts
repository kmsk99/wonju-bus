import { BusRouteInfo } from './types';

/**
 * 웹·앱 공통 검색 규칙 (출시 전 개선 명세 A).
 * 정규화 → 정확/접두/포함 순위 → 초성 → 가까운 후보. 외부 의존성 없는 순수 함수입니다.
 */
export interface RouteEntry { name: string; origin: string; destination: string }
export interface StopEntry { name: string; routeCount: number }
interface RouteRow extends RouteEntry { number: string; ends: string[]; cho: string[] }
interface StopRow extends StopEntry { forms: string[]; cho: string[] }
export interface SearchIndex { routes: RouteRow[]; stops: StopRow[] }
export interface SearchResult { routes: RouteEntry[]; stops: StopEntry[]; stopsFirst: boolean }
export interface Candidate { kind: 'route' | 'stop'; name: string }

/** 사용자가 흔히 쓰는 이름 → 데이터에 실제 존재하는 종점 이름. 존재하지 않는 종점은 추가하지 않습니다(테스트가 검증). */
export const STOP_ALIASES: readonly (readonly [RegExp, string])[] = [
  [/^(?:시외|고속)?버스터미널$/, '터미널'],
];
const SUFFIX = /(?:시내버스공영정류장|공영정류장|정류장|종점)$/;
const HYPHENS = /[‐-―−－]/g;
const CHOSEONG = 'ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ';

/** 공백 제거, 소문자, 전각 숫자→반각, 하이픈류→"-", "버스"·숫자 뒤 "번" 제거, 종점 별칭. */
export function normalizeQuery(raw: string): string {
  let text = raw
    .replace(/[０-９]/g, c => String.fromCharCode(c.charCodeAt(0) - 0xfee0))
    .replace(/\s+/g, '')
    .toLowerCase()
    .replace(HYPHENS, '-');
  for (const [pattern, stop] of STOP_ALIASES) if (pattern.test(text)) text = stop;
  return text.replace(/버스/g, '').replace(/(?<=[0-9-])번/g, '');
}
export const stripStopSuffix = (name: string) => name.replace(SUFFIX, '') || name;
export const isChoseongQuery = (q: string) => /^[ㄱ-ㅎ]+$/.test(q);
export const isRouteNumberQuery = (q: string) => /^[0-9-]+$/.test(q);
export function choseong(text: string): string {
  let out = '';
  for (const ch of text) {
    const code = ch.charCodeAt(0) - 0xac00;
    out += code >= 0 && code <= 11171 ? CHOSEONG[Math.floor(code / 588)] : ch;
  }
  return out;
}

export function buildSearchIndex(routes: Map<string, BusRouteInfo>, stops: Map<string, Set<string>>): SearchIndex {
  const normalize = (text: string) => text.replace(/\s+/g, '').toLowerCase();
  const endForms = (name: string) => {
    const n = normalize(name);
    return n === '' || n === '-' ? [] : [...new Set([n, stripStopSuffix(n)])];
  };
  return {
    routes: [...routes].map(([name, info]) => {
      const ends = [...new Set([...endForms(info.origin), ...endForms(info.destination)])];
      return { name, origin: info.origin, destination: info.destination, number: normalize(name), ends, cho: ends.map(choseong) };
    }),
    stops: [...stops].map(([name, set]) => {
      const forms = endForms(name);
      return { name, routeCount: set.size, forms, cho: forms.map(choseong) };
    }),
  };
}

/** 0 정확 → 1 접두 → 2 포함, 불일치 -1. */
const tier = (field: string, q: string) => (field === q ? 0 : field.startsWith(q) ? 1 : field.includes(q) ? 2 : -1);
function best(fields: string[], queries: string[]): number {
  let found = -1;
  for (const field of fields) for (const q of queries) {
    const t = tier(field, q);
    if (t >= 0 && (found < 0 || t < found)) found = t;
  }
  return found;
}
const byPopularity = (a: StopEntry, b: StopEntry) => b.routeCount - a.routeCount || a.name.localeCompare(b.name, 'ko');
const byRoute = (a: { name: string }, b: { name: string }) => a.name.localeCompare(b.name, 'ko', { numeric: true });

export function search(index: SearchIndex, raw: string, scope: 'all' | 'route' | 'stop' = 'all'): SearchResult {
  const q = normalizeQuery(raw);
  const wantRoutes = scope !== 'stop', wantStops = scope !== 'route';
  if (!q) {
    return {
      routes: wantRoutes ? [...index.routes].sort(byRoute) : [],
      stops: wantStops ? [...index.stops].sort(byPopularity) : [],
      stopsFirst: false,
    };
  }
  const cho = isChoseongQuery(q);
  const numeric = isRouteNumberQuery(q);
  const withoutSuffix = stripStopSuffix(q);
  const queries = withoutSuffix !== q && !cho ? [q, withoutSuffix] : [q];
  const tokens = raw.trim().split(/\s+/).map(normalizeQuery).filter(Boolean);

  const routeTier = (row: RouteRow): number => {
    const match = (token: string): number => {
      const t = tier(row.number, token);
      if (t >= 0 || isRouteNumberQuery(token)) return t;
      const e = isChoseongQuery(token) ? best(row.cho, [token]) : best(row.ends, [token, stripStopSuffix(token)]);
      return e < 0 ? -1 : e + 3;
    };
    const joined = match(q);
    if (tokens.length < 2) return joined;
    const each = tokens.map(match);
    const all = each.every(t => t >= 0) ? Math.max(...each) : -1;
    return joined >= 0 && (all < 0 || joined < all) ? joined : all;
  };
  const ranked = <T extends { name: string }>(rows: T[], rank: (row: T) => number) =>
    rows.map(row => ({ row, t: rank(row) })).filter(x => x.t >= 0);

  const routes = wantRoutes ? ranked(index.routes, routeTier).sort((a, b) => a.t - b.t || byRoute(a.row, b.row)) : [];
  // 번호만 입력하면 종점 이름의 숫자("태장2동")와 섞이지 않게 노선만 찾습니다.
  const stops = wantStops && !numeric
    ? ranked(index.stops, row => (cho ? best(row.cho, [q]) : best(row.forms, queries)))
        .sort((a, b) => a.t - b.t || byPopularity(a.row, b.row))
    : [];
  return {
    routes: routes.map(x => x.row),
    stops: stops.map(x => x.row),
    stopsFirst: stops.length > 0 && (routes.length === 0 || stops[0].t <= routes[0].t),
  };
}

function distance(a: string, b: string): number {
  const row = Array.from({ length: b.length + 1 }, (_, i) => i);
  for (let i = 1; i <= a.length; i++) {
    let diagonal = row[0];
    row[0] = i;
    for (let j = 1; j <= b.length; j++) {
      const above = row[j];
      row[j] = Math.min(row[j] + 1, row[j - 1] + 1, diagonal + (a[i - 1] === b[j - 1] ? 0 : 1));
      diagonal = above;
    }
  }
  return row[b.length];
}
const bigrams = (text: string) => new Set(Array.from({ length: Math.max(0, text.length - 1) }, (_, i) => text.slice(i, i + 2)));

/** 결과가 없을 때의 가까운 후보(편집거리 → 부분 일치), 최대 5개. */
export function suggest(index: SearchIndex, raw: string, limit = 5): Candidate[] {
  const q = stripStopSuffix(normalizeQuery(raw));
  if (!q || isChoseongQuery(q)) return [];
  const threshold = Math.max(1, Math.floor(q.length / 2));
  const grams = bigrams(q);
  const score = (fields: string[]): number | null => {
    let d = Infinity;
    for (const field of fields) d = Math.min(d, distance(q, field), distance(q, field.slice(0, q.length)));
    if (d <= threshold) return d;
    return fields.some(field => [...bigrams(field)].some(g => grams.has(g))) ? threshold + 1 : null;
  };
  const scored: { c: Candidate; d: number; pop: number }[] = [];
  for (const row of index.routes) {
    const d = score([row.number]);
    if (d !== null && d <= threshold) scored.push({ c: { kind: 'route', name: row.name }, d, pop: 0 });
  }
  for (const row of index.stops) {
    const d = score(row.forms);
    if (d !== null) scored.push({ c: { kind: 'stop', name: row.name }, d, pop: row.routeCount });
  }
  return scored.sort((a, b) => a.d - b.d || b.pop - a.pop || a.c.name.localeCompare(b.c.name, 'ko')).slice(0, limit).map(x => x.c);
}

export const popularStops = (index: SearchIndex, count = 4): StopEntry[] => [...index.stops].sort(byPopularity).slice(0, count);
