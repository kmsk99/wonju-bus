import assert from 'node:assert/strict';
import {
  invalidateSchedules, loadAllBusData, loadTerminals, scheduleStatus,
} from '../apps/site/src/entities/bus/api/loadBusData';

function snapshot(number: string) {
  return {
    [`wonju-bus-${number}.json`]: {
      routeInfo: {
        routeNumber: number, origin: 'A', destination: 'B', firstBusTime: '08:00',
        lastBusTime: '08:00', operationCount: '1', interval: '-',
      },
      operationInfo: [{
        operationNumber: '1', departureTime: '08:00', arrivalTime: '-',
        departureName: 'A', arrivalName: 'B', category: '공통', note: '',
      }],
    },
  };
}

async function main() {
  const originalFetch = globalThis.fetch;
  const originalNow = Date.now;
  const storage = Object.getOwnPropertyDescriptor(globalThis, 'localStorage');
  let now = Date.parse('2026-10-30T00:00:00Z');
  const checkedAt = '2026-10-29T12:00:00Z';
  const api = '/api/schedules';
  const bundle = '/data/snapshot.json';
  const meta = '/data/snapshot-meta.json';
  const calls: string[] = [];
  let remote = () => new Response('down', { status: 503 });
  let local = () => new Response('missing', { status: 404 });
  const routes = async () => (await loadAllBusData()).map(bus => bus.routeInfo.routeNumber);
  try {
    Object.defineProperty(globalThis, 'localStorage', {
      configurable: true, value: { getItem: () => null, setItem: () => {} },
    });
    Date.now = () => now;
    globalThis.fetch = async input => {
      const url = String(input);
      if (url.startsWith('/api/holidays?')) return new Response('', { status: 503 });
      calls.push(url);
      if (url === api) return remote();
      if (url === bundle) return local();
      if (url === meta) throw new Error('no metadata');
      throw new Error(`예상하지 못한 요청: ${url}`);
    };

    // 모든 원본이 실패해도 진행 중이던 요청은 해제되어 다음 조회가 가능하다.
    await assert.rejects(routes, /저장된 시간표를 읽을 수 없습니다/);
    assert.deepEqual(calls.splice(0), [api, bundle]);

    remote = () => new Response('{}');
    local = () => new Response(JSON.stringify(snapshot('2')));
    assert.deepEqual(await routes(), ['2']);
    assert.deepEqual(scheduleStatus(), { source: 'bundled' });
    assert.deepEqual(calls.splice(0), [api, bundle, meta]);

    remote = () => new Response(JSON.stringify(snapshot('10')), {
      headers: { 'X-Schedule-Checked-At': checkedAt },
    });
    now += 299999;
    assert.deepEqual(await routes(), ['2']);
    assert.deepEqual(calls, []);
    now += 1;
    assert.deepEqual(await Promise.all([routes(), loadTerminals()]), [['10'], ['A', 'B']]);
    assert.deepEqual(calls.splice(0), [api]);
    assert.deepEqual(scheduleStatus(), { source: 'online', checkedAt });

    // 수동 갱신이 실패하면 정상 사본과 원본 확인일을 유지한다.
    remote = () => new Response('{broken');
    invalidateSchedules();
    assert.deepEqual(await routes(), ['10']);
    assert.deepEqual(scheduleStatus(), { source: 'cached', checkedAt });
    assert.deepEqual(await routes(), ['10']);
    assert.deepEqual(calls.splice(0), [api]);

    remote = () => new Response(JSON.stringify(snapshot('20')));
    invalidateSchedules();
    assert.deepEqual(await routes(), ['20']);
    assert.equal(scheduleStatus().source, 'online');
    assert.equal(scheduleStatus().checkedAt, undefined);
    assert.deepEqual(calls, [api]);
  } finally {
    globalThis.fetch = originalFetch;
    Date.now = originalNow;
    if (storage) Object.defineProperty(globalThis, 'localStorage', storage);
    else Reflect.deleteProperty(globalThis, 'localStorage');
  }
  console.log('시간표 재시도·내장 사본·5분 캐시·확인일 보존 검증 통과');
}

main().catch(error => { console.error(error); process.exitCode = 1; });
