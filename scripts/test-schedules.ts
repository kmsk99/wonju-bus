import assert from 'node:assert/strict';
import { compareRoutes, directory, routeBuses, routeStops, timetable } from '../apps/site/src/entities/bus/model/timetable';
import { getCurrentDayTypes, isDayTypeMatch } from '../apps/site/src/entities/bus/model/dayTypeUtils';
import { departuresFromStop, operatesOn, operationApplies, timeMinutes, validateSnapshot } from '../apps/site/src/entities/bus/model/schedule';
import { buildSearchIndex, normalizeQuery, popularStops, search, STOP_ALIASES, suggest } from '../apps/site/src/entities/bus/model/search';
import { dayLabel, groupByHour, isStale, remainingText, routeEnds, towardLabel } from '../apps/site/src/entities/bus/model/format';
import { parseFavorites } from '../apps/site/src/entities/bus/model/favorites';
import { BusData } from '../apps/site/src/entities/bus/model/types';
import { ensureCalendar, holidayNames, koreaDate, validateHolidays } from '../apps/site/src/shared/lib/calendar/calendar';
import holidays from '../apps/site/src/shared/lib/calendar/holidays.json';
import snapshot from '../apps/site/public/data/snapshot.json';
import { getRouteCountForTerminal, loadAllBusData, loadBusData, loadTerminals } from '../apps/site/src/entities/bus/api/loadBusData';

const date = (s: string) => new Date(`${s}T00:00:00+09:00`);
for (const day of ['2025-01-27','2025-06-03','2026-03-02','2026-05-01','2026-06-03','2026-07-17','2026-10-03','2026-10-05','2027-12-27']) {
  assert.ok(holidayNames(date(day)).length, day);
  assert.deepEqual(getCurrentDayTypes(false, undefined, date(day)), ['공휴일','휴일','공통']);
  assert.equal(isDayTypeMatch('평일, 토요일', false, undefined, date(day)), false);
}
assert.equal(koreaDate(new Date('2026-10-04T15:00:00Z')), '2026-10-05');
assert.equal(isDayTypeMatch('평일, 토요일', false, undefined, date('2026-10-10')), true);
assert.equal(isDayTypeMatch('토, 일', false, undefined, date('2026-10-04')), true);
assert.deepEqual(getCurrentDayTypes(false, undefined, date('2099-01-03')), ['공통']);
assert.deepEqual(getCurrentDayTypes(true, false, date('2026-10-06')), ['방학','공통']);
for (const invalid of ['-','순환','통학12','24:00','09:60','abc','']) assert.equal(timeMinutes(invalid), null);
assert.equal(timeMinutes('8:05'), 485);
assert.throws(() => validateHolidays({}, 2026));
assert.throws(() => validateHolidays({ ...holidays['2026'], '2026-02-30': ['wrong'] }, 2026));
assert.throws(() => validateSnapshot({ 'wonju-bus-1.json': {routeInfo: {routeNumber:'1'},operationInfo:[{}]} }));

const buses = Object.entries(snapshot).map(([fileName, bus]) => ({ ...bus, fileName })) as BusData[];
const bus = (route: string) => buses.find(b => b.routeInfo.routeNumber === route)!;
assert.equal(operatesOn(bus('59'), date('2026-10-05')), false); // note-only restriction
assert.equal(operatesOn(bus('81'), date('2026-10-04')), false);
assert.equal(operatesOn(bus('조조'), date('2026-10-04')), false);
const op41 = bus('41(주말,공휴일)').operationInfo.find(op => op.operationNumber === '3')!;
assert.equal(operationApplies(bus('41(주말,공휴일)'), op41, date('2026-10-04')), false);
assert.equal(operationApplies(bus('41(주말,공휴일)'), op41, date('2026-10-10')), true);
assert.equal(operatesOn(bus('8(주말,공휴일)'), date('2026-10-04')), true); // location-specific note is not whole-route cancellation

function fixture(route: string, departureTime: string, arrivalTime = '-') : BusData {
  return { ...bus('10'), routeInfo: {...bus('10').routeInfo, routeNumber:route}, fileName:`wonju-bus-${route}.json`,
    operationInfo:[{ operationNumber:'1', departureTime, arrivalTime, departureName:'A',arrivalName:'B',category:'공통',note:''}] };
}
const service = [fixture('2(평일)','08:00'), fixture('2(토요일)','09:00'), fixture('2(일,공휴일)','10:00')];
let result = departuresFromStop(service, 'A', new Date('2026-10-02T22:00:00+09:00'));
assert.deepEqual(result.map(d => [d.routeNumber,d.isNextDay,d.nextDepartureMinutes]), [['2(일,공휴일)',true,720]]); // Saturday holiday
result = departuresFromStop(service,'A', new Date('2026-10-04T22:00:00+09:00'));
assert.equal(result[0].routeNumber,'2(일,공휴일)'); // Monday substitute holiday
result = departuresFromStop(service,'A', new Date('2026-10-05T22:00:00+09:00'));
assert.equal(result[0].routeNumber,'2(평일)');
result = departuresFromStop(service,'A', new Date('2026-12-31T22:00:00+09:00'));
assert.equal(result[0].routeNumber,'2(일,공휴일)');
assert.equal(departuresFromStop([fixture('10','08:00')], 'A',new Date('2026-10-06T08:00:01+09:00')).every(d => d.isNextDay),true);
assert.equal(departuresFromStop([fixture('10','08:00')], 'A',new Date('2026-10-06T07:59:59+09:00'))[0].nextDepartureMinutes,1);
assert.equal(departuresFromStop([fixture('10','08:00','12:00')], 'B',date('2026-10-06'))[0].departureTime,'12:00');
assert.equal(departuresFromStop([fixture('10','순환')], 'A',date('2026-10-06')).length,0);

// UI timetable uses the same holiday rules and both independent terminal departures.
assert.equal(directory(buses).routes.size, 64);
assert.deepEqual(['100', '2-1', '10', '2'].sort(compareRoutes), ['2', '2-1', '10', '100']);
assert.deepEqual(timetable(service, date('2026-10-03')).map(d => [d.route, d.time]), [['2', '10:00']]);
assert.deepEqual(timetable(service, date('2026-10-06')).map(d => [d.route, d.time]), [['2', '08:00']]);
const twoEnds = timetable([fixture('10', '08:00', '12:00')], date('2026-10-06'));
assert.deepEqual(twoEnds.map(d => [d.stop, d.destination, d.time]), [['A', 'B', '08:00'], ['B', 'A', '12:00']]);
assert.equal(new Date(twoEnds[1].at).toISOString(), '2026-10-06T03:00:00.000Z');
assert.equal(timetable([fixture('10', '순환')], date('2026-10-06')).length, 0);


// 검색 규칙(명세 A): 웹·앱 공통.
const dir = directory(buses);
const index = buildSearchIndex(dir.routes, dir.stops);
const names = (query: string, scope?: 'route' | 'stop') => { const r = search(index, query, scope); return { routes: r.routes.map(x => x.name), stops: r.stops.map(x => x.name), first: r.stopsFirst }; };
assert.equal(normalizeQuery(' ２－１ 번 '), '2-1');
assert.equal(normalizeQuery('2—1번버스'), '2-1');
assert.equal(normalizeQuery('시외 버스터미널'), '터미널');
assert.equal(normalizeQuery('번개시장'), '번개시장');
for (const [, target] of STOP_ALIASES) assert.ok(dir.stops.has(target), `별칭 대상 ${target} 종점이 데이터에 없습니다`);
assert.equal(names('2번').routes[0], '2');
assert.deepEqual(names('2번').stops, [], '번호만 입력하면 종점은 섞이지 않는다');
assert.equal(names('2-1번').routes[0], '2-1');
assert.equal(names('２－１').routes[0], '2-1');
assert.deepEqual(names('2').routes.slice(0, 3), ['2', '2-1', '21'], '정확 → 접두 → 포함, 동순위는 자연 정렬');
assert.deepEqual(names('10').routes.slice(0, 3), ['10', '100', '100-2']);
assert.ok(['2', '2-1'].every(r => names('횡성').routes.includes(r)));
assert.equal(names('횡성').stops[0], '횡성');
assert.equal(names('횡성').first, true);
assert.equal(names('2 횡성').routes[0], '2', '번호 + 종점 이름으로 노선 일치');
assert.equal(names('2번횡성').routes.includes('2'), false, '붙여 쓴 번호+종점은 토큰 규칙 밖');
assert.equal(names('관설동').stops[0], '관설동종점', '"종점" 접미사 없이도 일치');
assert.equal(names('관설동정류장').stops[0], '관설동종점');
assert.equal(names('장양리').stops[0], '장양리시내버스공영정류장');
assert.equal(names('ㄱㅅㄷ').stops[0], '관설동종점');
assert.equal(names('ㅎㅅ').stops[0], '횡성');
assert.ok(names('버스터미널').stops.includes('터미널') && names('시외버스터미널').stops[0] === '터미널' && names('고속버스터미널').stops[0] === '터미널');
assert.ok(names('버스터미널').routes.includes('공영 30'));
assert.deepEqual(names('시청'), { routes: [], stops: [], first: false }, '데이터에 없는 종점은 별칭을 만들지 않는다');
assert.equal(names('공영1').routes[0], '공영 1');
assert.equal(names('', 'route').routes.length, 64);
assert.deepEqual(names('2번', 'stop').routes, []);
assert.equal(suggest(index, '횡선')[0].name, '횡성', '오타는 가까운 후보를 제시');
assert.ok(suggest(index, '관설').some(c => c.name === '관설동종점'));
assert.ok(suggest(index, '횡선').length <= 5);
assert.equal(popularStops(index, 1)[0].name, '관설동종점');
assert.deepEqual(search(index, '999').routes, []);
assert.deepEqual(suggest(index, '999'), []);

// 시간·날짜 표기(명세 B).
const at = (hhmm: string) => new Date(`2026-11-30T${hhmm}:00+09:00`).getTime();
const clock = (hhmm: string, plus = 0) => at(hhmm) + plus;
assert.equal(remainingText(at('11:36'), clock('11:36', 20000), '11:36'), '곧 출발');
assert.equal(remainingText(at('11:36'), clock('11:35', 10000), '11:36'), '1분 후');
assert.equal(remainingText(at('11:36'), clock('11:10', 30000), '11:36'), '26분 후');
assert.equal(remainingText(at('12:00'), clock('11:01'), '12:00'), '59분 후');
assert.equal(remainingText(at('12:10'), clock('11:10'), '12:10'), '1시간 후');
assert.equal(remainingText(at('13:45'), clock('11:10'), '13:45'), '2시간 35분 후');
assert.equal(remainingText(at('14:10'), clock('11:10'), '14:10'), '오후 2:10 출발');
assert.equal(remainingText(at('21:20'), clock('11:10'), '21:20'), '오후 9:20 출발');
assert.equal(remainingText(at('11:00'), clock('11:02'), '11:00'), '');
assert.equal(dayLabel(date('2026-11-30'), 0), '오늘 · 11월 30일 (월) · 평일 시간표');
assert.equal(dayLabel(date('2026-11-30'), 1), '내일 · 12월 1일 (화) · 평일 시간표');
assert.equal(dayLabel(date('2026-11-28'), 0), '오늘 · 11월 28일 (토) · 토요일 시간표');
assert.equal(dayLabel(date('2026-11-28'), 1), '내일 · 11월 29일 (일) · 일요일·공휴일 시간표');
assert.equal(dayLabel(date('2026-10-02'), 1), '내일 · 10월 3일 (토) · 일요일·공휴일 시간표', '개천절');
assert.equal(towardLabel('관설동종점', '-'), null);
assert.equal(towardLabel('관설동종점', ''), null);
assert.equal(towardLabel('장양리', '장양리'), '순환');
assert.equal(towardLabel('관설동종점', '횡성'), '횡성 방면');
assert.equal(routeEnds({ origin: '관설동종점', destination: '-' }), '관설동종점');
assert.equal(routeEnds({ origin: '장양리', destination: '장양리' }), '장양리 순환');
assert.deepEqual(groupByHour([{ time: '05:10' }, { time: '05:50' }, { time: '06:00' }]).map(g => [g.hour, g.items.length]), [[5, 2], [6, 1]]);
assert.equal(isStale('2026-11-20T00:00:00Z', new Date('2026-11-30T09:00:00+09:00')), false);
assert.equal(isStale('2026-11-16T00:00:00Z', new Date('2026-11-30T09:00:00+09:00')), true);
assert.equal(routeStops(routeBuses(buses, '2'))[0], '관설동종점');
assert.deepEqual(parseFavorites([{ kind: 'route', name: '2' }, { kind: 'route', name: '2', from: 'x' }, { kind: 'route', name: '10', from: '관설동종점' }, { kind: 'stop', name: '횡성', from: 'y' }, { kind: 'bad', name: 'z' }, null]),
  [{ kind: 'route', name: '2' }, { kind: 'route', name: '10', from: '관설동종점' }, { kind: 'stop', name: '횡성' }], '이전 즐겨찾기 형식 호환·중복 제거');

async function integration() {
  let requests = 0;
  const original = globalThis.fetch;
  const originalStorage = Object.getOwnPropertyDescriptor(globalThis, 'localStorage');
  Object.defineProperty(globalThis, 'localStorage', { configurable: true, value: {
    getItem: (key: string) => key === 'holidays:2026' ? JSON.stringify({...holidays['2026'], '2026-10-06':['temporary test']}) : null,
    setItem: () => {},
  }});
  globalThis.fetch = async input => {
    if (String(input).startsWith('/api/holidays')) return new Response(JSON.stringify({fallback:true, holidays: holidays[String(input).slice(-4) as keyof typeof holidays]}));
    requests++;
    return new Response(JSON.stringify(snapshot));
  };
  try {
    await ensureCalendar(date('2026-10-05'));
    assert.deepEqual(holidayNames(date('2026-10-06')), ['temporary test'], 'Server bundle must not replace newer client cache');
    await Promise.all([loadAllBusData(), loadAllBusData(), loadTerminals()]);
    assert.equal(requests, 1, 'Deduplicate simultaneous schedule requests');
    assert.equal((await loadBusData('2(평일)'))?.routeInfo.routeNumber, '2(평일)');
    assert.equal(await loadBusData('1'), null, 'Never match route 1 to 10 or 100');
    const expected = new Set(buses.filter(b => b.operationInfo.some(op => [op.departureName,op.arrivalName].includes('관설동종점'))).map(b => b.routeInfo.routeNumber.replace(/\(.*\)/,''))).size;
    assert.equal(getRouteCountForTerminal('관설동종점'), expected, 'Count routes rather than timetable rows');
  } finally {
    globalThis.fetch = original;
    if (originalStorage) Object.defineProperty(globalThis, 'localStorage', originalStorage);
    else Reflect.deleteProperty(globalThis, 'localStorage');
  }
  console.log('운행일·공휴일·KST·자정·비고 제한·API 동시 요청 회귀 검증 통과');
}
integration().catch(error => { console.error(error); process.exitCode = 1; });
