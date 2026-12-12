import assert from 'node:assert/strict';
import { test } from 'node:test';
import { WonjuBusCrawler } from './busCrawler';

function table(content: string) {
  return `<div id="content"><div class="sub_inner"><div class="para tbl_cont"><div>
    <table>${content}</table>
  </div></div></div></div>`;
}

test('B발에만 발이 붙어도 A와 B의 출발 열을 구분한다', async () => {
  const original = globalThis.fetch;
  globalThis.fetch = async input => {
    if (String(input).endsWith('/bus04.do')) return new Response(table(
      '<tbody><tr><td>2</td><td>A</td><td>B</td><td>06:00</td><td>07:00</td><td>1</td><td>-</td></tr></tbody>',
    ));
    assert.ok(String(input).endsWith('/bus04Detail.do'));
    return new Response(table(`
      <thead><tr><th>번호</th><th>A</th><th>B발</th></tr></thead>
      <tbody><tr><td>1</td><td>06:00</td><td>07:00</td></tr></tbody>`));
  };
  try {
    const bus = await new WonjuBusCrawler().getBusInfo('2');
    assert.ok(bus);
    const row = bus.operationInfo[0];
    assert.deepEqual(
      [row.departureName, row.departureTime, row.arrivalName, row.arrivalTime],
      ['A', '06:00', 'B', '07:00'],
    );
  } finally {
    globalThis.fetch = original;
  }
});
