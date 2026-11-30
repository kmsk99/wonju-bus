import { DAY_MS, dayStart, koreaDate, KST_OFFSET } from '../../../shared/lib/calendar/calendar';
import { getCurrentDayTypes } from './dayTypeUtils';
import { BusRouteInfo } from './types';

/** 현재 분 안에 있는 출발까지 "곧 출발"로 취급하는 분 단위 차이(음수면 이미 출발). */
export const minutesUntil = (at: number, now: number) => Math.ceil((at - now) / 60000) || 0;
export const isUpcoming = (at: number, now: number) => minutesUntil(at, now) >= 0;

export function clockLabel(time: string): string {
  const [h, m] = time.split(':').map(Number);
  return `${h < 12 ? '오전' : '오후'} ${h % 12 || 12}:${String(m).padStart(2, '0')}`;
}
/** <1분 곧 출발, <60분 N분 후, <180분 H시간 M분 후, 그 이상은 시각만. */
export function remainingText(at: number, now: number, time: string): string {
  const mins = minutesUntil(at, now);
  if (mins < 0) return '';
  if (mins < 1) return '곧 출발';
  if (mins < 60) return `${mins}분 후`;
  if (mins < 180) return mins % 60 ? `${Math.floor(mins / 60)}시간 ${mins % 60}분 후` : `${mins / 60}시간 후`;
  return `${clockLabel(time)} 출발`;
}
/** 목록 행처럼 시각이 이미 보이는 곳에서는 3시간 이상 남은 출발에 보조 문구를 붙이지 않습니다. */
export const shortRemaining = (at: number, now: number, time: string) => (minutesUntil(at, now) >= 180 ? '' : remainingText(at, now, time));

const WEEKDAYS = ['일', '월', '화', '수', '목', '금', '토'];
export function dayTypeLabel(date: Date): string {
  const types = getCurrentDayTypes(false, undefined, date);
  if (types.includes('공휴일') || types.includes('일요일')) return '일요일·공휴일';
  if (types.includes('토요일')) return '토요일';
  if (types.includes('평일')) return '평일';
  return '운행 구분 확인 필요';
}
/** "오늘 · 11월 30일 (월) · 평일 시간표" */
export function dayLabel(now: Date, offset: 0 | 1): string {
  const date = new Date(dayStart(now) + offset * DAY_MS);
  const [, month, day] = koreaDate(date).split('-').map(Number);
  const weekday = WEEKDAYS[new Date(date.getTime() + KST_OFFSET).getUTCDay()];
  const type = dayTypeLabel(date);
  return `${offset === 0 ? '오늘' : '내일'} · ${month}월 ${day}일 (${weekday}) · ${type}${type.endsWith('필요') ? '' : ' 시간표'}`;
}
export function koreaMonthDay(iso: string, style: 'korean' | 'slash'): string {
  const [, month, day] = koreaDate(new Date(iso)).split('-').map(Number);
  return style === 'korean' ? `${month}월 ${day}일` : `${month}/${day}`;
}

const blank = (name: string) => name.trim() === '' || name.trim() === '-';
/** 목적지 표기. 비어 있거나 "-"면 null, 출발지와 같으면 순환. 호출부는 null일 때 "방면"을 붙이지 않습니다. */
export function towardLabel(stop: string, destination: string): string | null {
  if (blank(destination)) return null;
  return destination === stop ? '순환' : `${destination} 방면`;
}
export function routeEnds(info: Pick<BusRouteInfo, 'origin' | 'destination'>): string {
  if (blank(info.destination)) return info.origin;
  if (info.origin === info.destination) return `${info.origin} 순환`;
  return `${info.origin} – ${info.destination}`;
}
/** 숫자 노선은 "2번", 그 외("조조", "공영 1")는 이름 그대로. */
export const routeTitle = (name: string) => (/^[0-9-]+$/.test(name) ? `${name}번` : name);

export function groupByHour<T extends { time: string }>(entries: T[]): { hour: number; items: T[] }[] {
  const groups: { hour: number; items: T[] }[] = [];
  for (const entry of entries) {
    const hour = Number(entry.time.split(':')[0]);
    const last = groups[groups.length - 1];
    if (last?.hour === hour) last.items.push(entry);
    else groups.push({ hour, items: [entry] });
  }
  return groups;
}
export const spokenTime = (time: string) => {
  const [h, m] = time.split(':').map(Number);
  return m ? `${h}시 ${m}분` : `${h}시`;
};
export const STALE_DAYS = 10;
export const isStale = (checkedAt: string | undefined, now: Date) =>
  !!checkedAt && now.getTime() - new Date(checkedAt).getTime() > STALE_DAYS * DAY_MS;
/** "7:00"과 "11:45"의 자릿수를 맞추기 위해 한 자리 시 앞에 숫자 폭 공백을 둡니다(tabular 숫자와 함께 사용). */
export const alignTime = (time: string) => time.padStart(5, '\u2007');
