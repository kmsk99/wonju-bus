export const metadata = { title: '지원·문의 · 원주버스', description: '원주버스 사용 안내와 문의 방법입니다.' };

const FAQ = [
  { q: '버스 위치나 도착 시간을 실시간으로 알려 주나요?', a: '아니요. 원주버스는 종점에서 출발하는 시간표를 보여 줍니다. “N분 후”는 현재 시각과 시간표를 비교한 값이며, 실제 버스 위치나 도착 예측이 아니에요. 도로 사정에 따라 실제 출발은 달라질 수 있어요.' },
  { q: '방학이나 통학 운행은 어떻게 확인하나요?', a: '방학 기간은 학교와 노선마다 달라 자동으로 구분하지 못해요. 시간 옆에 비고가 있으면 그 내용을 확인하시고, 자세한 운행은 원주시 공지를 참고해 주세요.' },
  { q: '시간표는 얼마나 자주 갱신되나요?', a: '매주 원주시 ITS의 시간표를 확인해 바뀐 내용이 있으면 반영합니다. 화면의 “확인” 날짜가 마지막으로 확인한 날이에요. 확인이 오래 늦어지면 화면에 안내가 나타납니다.' },
  { q: '인터넷이 없어도 쓸 수 있나요?', a: '한 번 불러온 시간표는 기기에 저장되어, 연결이 없을 때는 저장된 시간표를 보여 줘요. 웹사이트는 완전한 오프라인 사용을 지원하지 않습니다. 저장된 시간표를 쓰는 중이면 화면에 표시돼요.' },
];

export default function SupportPage() {
  return <article className="prose">
    <h1>지원·문의</h1>
    <p>원주버스는 원주시 버스의 종점 출발 시간표를 한눈에 찾아보는 서비스입니다.</p>
    <p>시간표는 원주시 ITS(http://its.wonju.go.kr)의 공개 자료를 바탕으로 합니다. 원주시나 원주시 ITS가 만든 공식 앱이 아닌 독립 서비스예요.</p>

    <h2>자주 묻는 질문</h2>
    <dl className="faq">{FAQ.map(item => <div key={item.q}><dt>{item.q}</dt><dd>{item.a}</dd></div>)}</dl>

    <h2>문의</h2>
    <p>오류 제보와 문의는 GitHub Issues에 남겨 주세요. 개인정보는 적지 말아 주세요.</p>
    <p><a className="outline-button" href="https://github.com/kmsk99/wonju-bus/issues">GitHub Issues 열기</a></p>
    <p className="prose-meta">운영 주체 HelloDoing</p>
  </article>;
}
