import assert from 'node:assert/strict';
import { test } from 'node:test';
import {
  getRouteCountForTerminal, invalidateSchedules, loadTerminals,
} from '../apps/site/src/entities/bus/api/loadBusData';
import { isStale, isUpcoming } from '../apps/site/src/entities/bus/model/format';
import { departuresFromStop } from '../apps/site/src/entities/bus/model/schedule';
import { normalizeQuery } from '../apps/site/src/entities/bus/model/search';

function service(origin: string) {
  return {
    routeInfo: {
      routeNumber: '2', origin, destination: 'B', firstBusTime: '08:00',
      lastBusTime: '08:00', operationCount: '1', interval: '-',
    },
    operationInfo: [{
      operationNumber: '1', departureName: origin, arrivalName: 'B',
      departureTime: '08:00', arrivalTime: '-', category: '공통', note: '',
    }],
  };
}

test('출발 1초 뒤에는 화면과 종점 조회 모두 오늘 출발에서 제외한다', () => {
  const at = Date.parse('2026-10-30T08:00:00+09:00');
  const today = (now: number) =>
    departuresFromStop([service('A')], 'A', new Date(now)).some(x => !x.isNextDay);
  assert.equal(today(at), true);
  assert.equal(isUpcoming(at, at), true);
  assert.equal(today(at + 1000), false);
  assert.equal(isUpcoming(at, at + 1000), false);
});

test('새 시간표에서 빠진 종점의 노선 수는 0이다', async () => {
  const original = globalThis.fetch;
  const storage = Object.getOwnPropertyDescriptor(globalThis, 'localStorage');
  let origin = 'A';
  try {
    Object.defineProperty(globalThis, 'localStorage', {
      configurable: true, value: { getItem: () => null },
    });
    globalThis.fetch = async input => {
      if (String(input).startsWith('/api/holidays?')) return new Response(null, { status: 503 });
      assert.equal(String(input), '/api/schedules');
      return Response.json({ 'wonju-bus-2.json': service(origin) });
    };
    assert.deepEqual(await loadTerminals(), ['A', 'B']);
    assert.equal(getRouteCountForTerminal('A'), 1);
    origin = 'C';
    invalidateSchedules();
    assert.deepEqual(await loadTerminals(), ['B', 'C']);
    assert.equal(getRouteCountForTerminal('A'), 0);
  } finally {
    globalThis.fetch = original;
    if (storage) Object.defineProperty(globalThis, 'localStorage', storage);
    else Reflect.deleteProperty(globalThis, 'localStorage');
  }
});

// Flutter와 같은 입력으로 웹의 기준 동작도 확인한다.
test('웹은 정확히 10일에는 경고하지 않고 10일 1시간에는 경고한다', () => {
  const checked = '2026-11-20T00:00:00Z';
  assert.equal(isStale(checked, new Date('2026-11-30T00:00:00Z')), false);
  assert.equal(isStale(checked, new Date('2026-11-30T01:00:00Z')), true);
});

test('웹은 노선 번호 뒤의 번만 제거하고 번개시장은 보존한다', () => {
  assert.equal(normalizeQuery('2번'), '2');
  assert.equal(normalizeQuery('번개시장'), '번개시장');
});
