import assert from 'node:assert/strict';
import { getTimeUntilNextBus } from '../apps/site/src/entities/bus/api/loadBusData';
import { departuresFromStop, operationApplies, validateSnapshot } from '../apps/site/src/entities/bus/model/schedule';
import { directory, routeBuses, routeStops, timetable } from '../apps/site/src/entities/bus/model/timetable';
import type { BusData, BusOperationInfo } from '../apps/site/src/entities/bus/model/types';

const row: BusOperationInfo = {
  operationNumber: '1', departureName: 'A', arrivalName: 'B',
  departureTime: '08:00', arrivalTime: '-', category: '공통', note: '',
};
function service(routeNumber: string, ...operations: BusOperationInfo[]): BusData {
  return {
    routeInfo: {
      routeNumber, origin: 'A', destination: 'B', firstBusTime: '08:00',
      lastBusTime: '08:00', operationCount: String(operations.length), interval: '-',
    },
    operationInfo: operations,
  };
}

const friday = new Date('2026-10-30T12:00:00+09:00');
const saturday = new Date('2026-10-31T12:00:00+09:00');
const holiday = new Date('2026-10-09T12:00:00+09:00');

// 파일명 조건과 행 조건은 동시에 만족해야 하며, 비고는 해당 행만 제외한다.
const mixed = {
  ...service('공영 2', row),
  fileName: 'wonju-bus-공영 2(평일, 토요일).json',
};
assert.equal(operationApplies(mixed, { ...row, category: '토, 공휴일' }, friday), false);
assert.equal(operationApplies(mixed, { ...row, category: '토, 공휴일' }, saturday), true);
assert.equal(operationApplies(mixed, { ...row, category: '토, 공휴일' }, holiday), false);
for (const note of ['토ㆍ일ㆍ공휴일 미운행', '토요일 운행안함', '평일만 운행']) {
  assert.equal(operationApplies(mixed, { ...row, note }, friday), true, note);
  assert.equal(operationApplies(mixed, { ...row, note }, saturday), false, note);
}

// 같은 시각·종점도 목적지나 비고가 다르면 보존하고, 노선 번호는 자연 정렬한다.
const variants = [
  service('10', row),
  service('2(평일)', row, { ...row, departureTime: '8:00', operationNumber: '2' }),
  service('2', row, { ...row, note: '시장 경유' }, { ...row, arrivalName: 'C' }),
  service('2-1', { ...row, departureName: '-', arrivalTime: '07:59' }),
];
assert.deepEqual(timetable(variants, friday).map(d => [d.route, d.stop, d.destination, d.time, d.note]), [
  ['2-1', 'B', '-', '07:59', ''],
  ['2', 'A', 'B', '08:00', ''],
  ['2', 'A', 'B', '08:00', '시장 경유'],
  ['2', 'A', 'C', '08:00', ''],
  ['10', 'A', 'B', '08:00', ''],
]);
const dir = directory(variants);
assert.deepEqual(dir.stops.get('A'), new Set(['2', '10']));
assert.equal(dir.stops.has('-'), false);
assert.deepEqual(routeBuses(variants, '2'), [variants[1], variants[2]]);
assert.deepEqual(routeBuses(variants, '2(평일)'), [variants[1]]);
assert.deepEqual(routeStops([service('2', { ...row, departureName: 'C' }, row)]), ['A', 'B', 'C']);
assert.deepEqual(routeStops([]), []);

// 한국 시각 23:59:00.000과 1ms 뒤. 같은 표를 다음 날에 그대로 복제하지 않는다.
const midnight = new Date('2026-10-30T15:00:00.000Z');
const last = new Date('2026-10-30T14:59:00.000Z');
const after = new Date('2026-10-30T14:59:00.001Z');
assert.equal(getTimeUntilNextBus('23:59', last), 0);
assert.equal(getTimeUntilNextBus('23:59', after), -1);
assert.equal(getTimeUntilNextBus('00:00', after), -1);
assert.equal(getTimeUntilNextBus(' 0:00 ', midnight), 0);
assert.equal(getTimeUntilNextBus('23:59', midnight), 1439);
assert.equal(getTimeUntilNextBus('24:00', midnight), -1);
const night = [
  service('2(토요일)', row, {
    ...row, departureTime: '-', arrivalTime: '0:00', operationNumber: '추가', note: '임시',
  }),
  service('10(평일)', { ...row, departureName: 'B', departureTime: '23:59' }),
];
assert.deepEqual(departuresFromStop(night, 'B', last).map(d => d.nextDepartureMinutes), [0, 1]);
assert.deepEqual(departuresFromStop(night, 'B', after), [{
  routeNumber: '2(토요일)', departureTime: '0:00', nextDepartureMinutes: 1,
  category: '공통', note: '임시', isFromTerminal: false, isNextDay: true, tripIndex: 2,
}]);

// 정상 노선이 먼저 있어도 뒤쪽 파일이나 행의 손상을 무시하지 않는다.
const valid = { 'wonju-bus-10.json': service('10', row) };
assert.deepEqual(validateSnapshot(valid), valid);
for (const file of ['wonju-bus-.json', 'wonju-bus-a/b.json', 'wonju-bus-a\\b.json', '2.json']) {
  assert.throws(() => validateSnapshot({ ...valid, [file]: service('2', row) }), /Invalid schedule/, file);
}
const bus = service('2', row);
for (const broken of [
  { ...bus, routeInfo: { ...bus.routeInfo, interval: 30 } },
  { ...bus, operationInfo: [] },
  { ...bus, operationInfo: [row, null] },
  { ...bus, operationInfo: [row, { ...row, note: false }] },
]) {
  assert.throws(() => validateSnapshot({ ...valid, 'wonju-bus-2.json': broken }), /Invalid schedule/);
}
console.log('운행 조건·시간표 통합·자정 경계·snapshot 검증 통과');
