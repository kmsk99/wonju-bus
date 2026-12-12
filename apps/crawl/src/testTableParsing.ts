import assert from 'node:assert/strict';
import { WonjuBusCrawler } from './busCrawler';

function table(headers: string[], rows: string[][]) {
  const head = headers.map(name => `<th>${name}</th>`).join('');
  const body = rows.map(row => `<tr>${row.map(cell => `<td>${cell}</td>`).join('')}</tr>`).join('');
  return `<div id="content"><div class="sub_inner"><div class="para tbl_cont"><div>
    <table><thead><tr>${head}</tr></thead><tbody>${body}</tbody></table>
  </div></div></div></div>`;
}

const list = table([], [
  ['안내', '목록보다 짧은 행'],
  [' ', 'A', 'B', '06:00', '22:00', '1', '-'],
  [' 2(평일) ', ' 한라비디발 ', ' 횡성 ', ' 6:00 ', ' 23:59 ', ' 2 ', ' - '],
]);
const route = {
  routeNumber: '2(평일)', origin: '한라비발디', destination: '횡성',
  firstBusTime: '6:00', lastBusTime: '23:59', operationCount: '2', interval: '-',
};

async function main() {
  const original = global.fetch;
  let detail = table(['번호', '운행일', ' 한라비디발 발 ', '비고', ' 횡성발 '], [
    [' 1 ', ' 평일 ', ' 6:00 ', ' 한라비디발 경유 ', ' 07:10 '],
    [' 2 ', ' ', '', ' ', ' 08:00 '],
    ['', '평일', '09:00', '', '09:30'],
    ['3', '평일', ' ', '시각 누락', ' '],
    ['4', '평일', '10:00', '열 누락'],
  ]);
  global.fetch = async input => {
    if (String(input).endsWith('/bus04.do')) return new Response(list);
    if (String(input).endsWith('/bus04Detail.do')) return new Response(detail);
    throw new Error(`예상하지 못한 요청: ${input}`);
  };
  try {
    const crawler = new WonjuBusCrawler();
    assert.deepEqual(await crawler.getBusRouteNumbers(), [route]);
    const bus = await crawler.getBusInfo(route.routeNumber);
    assert.deepEqual(bus?.routeInfo, route);
    assert.deepEqual(bus?.operationInfo, [
      {
        operationNumber: '1', departureName: '한라비발디', arrivalName: '횡성',
        departureTime: '6:00', arrivalTime: '07:10', category: '평일', note: '한라비발디 경유',
      },
      {
        operationNumber: '2', departureName: '한라비발디', arrivalName: '횡성',
        departureTime: '', arrivalTime: '08:00', category: '공통', note: '',
      },
    ]);

    // '발'이 없는 최소 3열 표에서는 위치로 종점을 찾고 원문 표시는 유지한다.
    detail = table(['번호', '기점', '종점'], [['추가', '순환', '-']]);
    const minimal = await crawler.getBusInfo(route.routeNumber);
    assert.deepEqual(minimal?.operationInfo, [{
      operationNumber: '추가', departureName: '기점', arrivalName: '종점',
      departureTime: '순환', arrivalTime: '-', category: '공통', note: '',
    }]);

    detail = table(['번호', 'A발'], [['1', '09:00', '10:00']]);
    assert.equal(await crawler.getBusInfo(route.routeNumber), null, '헤더가 3칸 미만');
    detail = table(['번호', 'A발', 'B발'], [['1', ' ', ''], ['2', '09:00']]);
    assert.equal(await crawler.getBusInfo(route.routeNumber), null, '유효한 행이 없음');
  } finally {
    global.fetch = original;
  }
  console.log('ITS 목록·가변 열·누락 행·문구 보정 검증 통과');
}

main().catch(error => { console.error(error); process.exitCode = 1; });
