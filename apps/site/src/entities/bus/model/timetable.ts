import { dayStart } from '../../../shared/lib/calendar/calendar';
import { parseBusFileName } from './dayTypeUtils';
import { operationApplies, timeMinutes } from './schedule';
import { BusData } from './types';

export const routeKey = (bus: BusData) => parseBusFileName(bus.fileName ?? `wonju-bus-${bus.routeInfo.routeNumber}.json`).routeNumber;
export const compareRoutes = (a: string, b: string) => a.localeCompare(b, 'ko', { numeric: true });
export function directory(buses: BusData[]) {
  const routes = new Map<string, BusData['routeInfo']>();
  const stops = new Map<string, Set<string>>();
  for (const bus of buses) {
    const route = routeKey(bus);
    if (!routes.has(route)) routes.set(route, bus.routeInfo);
    for (const op of bus.operationInfo) for (const name of [op.departureName, op.arrivalName]) {
      if (!name.trim() || name === '-') continue;
      if (!stops.has(name)) stops.set(name, new Set());
      stops.get(name)!.add(route);
    }
  }
  return { routes, stops };
}
export interface TimetableDeparture { route: string; stop: string; destination: string; time: string; at: number; note: string }
/** Both ITS time columns describe terminal departures. Apply every day's variant before grouping. */
export function timetable(buses: BusData[], date: Date): TimetableDeparture[] {
  const entries: TimetableDeparture[] = [], seen = new Set<string>();
  for (const bus of buses) for (const op of bus.operationInfo) {
    if (!operationApplies(bus, op, date)) continue;
    for (const [stop, destination, time] of [[op.departureName, op.arrivalName, op.departureTime], [op.arrivalName, op.departureName, op.arrivalTime]]) {
      const minutes = timeMinutes(time);
      if (minutes === null || !stop.trim() || stop === '-') continue;
      const route = routeKey(bus), at = dayStart(date) + minutes * 60000;
      const key = `${route}|${stop}|${destination}|${at}|${op.note}`;
      if (seen.has(key)) continue;
      seen.add(key);
      entries.push({ route, stop, destination, time, at, note: op.note });
    }
  }
  return entries.sort((a, b) => a.at - b.at || compareRoutes(a.route, b.route));
}

/** 같은 노선의 평일/토요일/일요일 파일을 한 노선으로 묶습니다. */
export const routeBuses = (buses: BusData[], name: string) => buses.filter(b => routeKey(b) === name || b.routeInfo.routeNumber === name);
/** 노선 이름이 앞쪽(출발 → 종점)이 되도록 정렬한 출발 종점 목록. */
export function routeStops(variants: BusData[]): string[] {
  const names = [...directory(variants).stops.keys()];
  const info = variants[0]?.routeInfo;
  const rank = (n: string) => (info && n === info.origin ? 0 : info && n === info.destination ? 1 : 2);
  return names.sort((a, b) => rank(a) - rank(b));
}
