# 원주버스 UI/UX 구현 검토 — 2026-10-28

## 범위와 작업 보존

현재 Flutter 앱과 로컬 Next.js 사이트의 홈·노선/종점 검색·목록·상세·출발 종점/날짜·남은 출발·뒤로 이동·즐겨찾기·데이터 상태를 구현하고 검증했다. 기존 teal/ink 색상과 Material/기존 SVG 아이콘 방식을 유지했다. 실시간 도착 예측으로 표현하지 않으며 기존 한국 시간·공휴일·운행일 판정 함수를 재사용했다.

읽은 프로젝트 문서: `AGENTS.md`, `docs/release-1.1.0.md`, `docs/status.md`, `docs/architecture.md`, `docs/operations.md`. 별도 브랜드/디자인 시스템 문서는 발견하지 않았다. 기존 테마와 화면의 한국어 용어가 기준이다. 변경 diff만 평가하는 작업이 아니라 현재 화면 흐름 전체의 수정 요청이므로 better-interface의 읽기 전용/다른 리뷰로 이관 규칙은 적용하지 않았다.

기존 미커밋 변경은 보존했다. 시작 시 `git diff --binary`와 상태를 `/tmp/wonju-uiux-sol-20261028/baseline.diff`, `baseline-status.txt`에 저장했다. reset/revert/stash, 커밋/push/배포, 데이터 재수집/운영 DB 변경, DNS/Cloudflare 변경, 스토어/Release 업로드는 하지 않았다. 앱 ID·서명 설정·버전·공개 APK 메타데이터를 수정하지 않았다.

- Codex 세션: `01a18067-a9aa-7922-a3d3-7cb3642f30ff`
- 작업 경로: `/Users/mason/project/hellodoing/wonju-bus`
- 진행 기록/로그: `/tmp/wonju-uiux-sol-20261028/`
- 브라우저: ego-browser의 새 taskSpace **131** 하나만 사용. 초기 로컬 dev, 최종 로컬 production build에서 검사했다. 운영 사이트를 새 코드의 증거로 사용하지 않았다.
- Android: 작업 시작 시 해당 앱이 없던 headless `fitforge_pixel`에 이 작업의 앱만 설치했다. debug → release 서명 차이로 작업 중 설치한 debug 앱만 제거한 후 release APK를 설치했다.

## 순차 루프 1 — 정보 구조와 주요 과업

**검사:** 원본 웹 홈 → 노선 검색 → 상세, 실제 Android 홈 → 노선 상세를 렌더링했다. 종점 화면의 내부 분류/이동을 소스와 수정 후 실제 실행으로 대조했다. 원본 웹 검색은 91개 시간표 파일을 노선처럼 노출했고 `2(평일)`, `2(토요일)` 등을 따로 선택해야 했다. 노선 상세는 날짜/출발 종점 선택 없이 회차 두 열을 펼치는 카드였으며 펼침은 pointer-only였다. Flutter 종점 화면은 선택한 종점에서 출발하는 시각에 `출발/반대 종점`이라는 원본 열 분류를 덧붙였고 출발 카드에서 노선 시간표를 바로 열 수 없었다.

**구현:** 웹에 공통 Directory/Timetable을 도입하여 64개 고유 노선으로 묶고 자연 정렬했다. 홈에서 바로 검색하고 즐겨찾기를 저장한다. 상세는 출발 종점·오늘/내일·남은 출발을 선택한다. 기존 운행일 필터를 통과한 양쪽 종점 출발을 독립적으로 계산한다. 종점은 노선별 다음 출발과 전체 연결 노선으로 이동할 수 있다. Flutter 종점도 같은 과업 순서로 바꾸고 카드에서 선택한 종점의 노선 상세로 바로 이동한다. 날짜 변경 시 방향을 불필요하게 초기화하지 않는다. 즐겨찾기 이름에 노선/종점을 포함했다.

**렌더/상호작용/검증:** 웹에서 `2-1` 검색·저장·상세·횡성 출발·내일·전체 시간·종점·다시 노선 진입을 실행했다. Android에서 노선 상세의 날짜/방향, 즐겨찾기 저장, 홈 복귀와 종점 결과를 실행했다. 웹 lint/TypeScript 검사, 기존 Flutter 22개 테스트 통과. analyzer의 네 가지 중괄호 style info는 수정했다.

| Before | After | 실제 증거 |
| --- | --- | --- |
| 웹 홈이 선택 안내 위주 | 홈에서 직접 검색 | `dist/qa/uiux-loop-1/web-home-before.png` → `web-home-after.png` |
| 요일 파일별 노선 검색 | 고유 번호·기종점 검색 | `dist/qa/uiux-loop-1/web-search-before.png` → `web-search-after.png` |
| 날짜/방향 선택 없는 회차 카드 | 종점·날짜·남은 출발 | `dist/qa/uiux-loop-1/web-route-before.png` → `web-route-after.png`, `web-direction-tomorrow.png` |
| Flutter 노선 상세의 날짜/방향 | 수정 후 방향 유지·저장 | `dist/qa/uiux-loop-1/flutter-route-before.png` → `flutter-route-after.png`, `flutter-tomorrow-direction.png` |
| 종점의 내부 열 분류/간접 이동 | 노선별 다음 출발에서 직접 이동 | `dist/qa/uiux-loop-1/flutter-terminal-after.png`, `web-terminal-after.png` |
| 저장 진입점 | 홈에서 다시 열기 | `dist/qa/uiux-loop-1/flutter-favorites-after.png`, `web-favorites-after.png` |

루프 완료 후 `/tmp/wonju-uiux-sol-20261028/progress.md`에 결과와 다음 단계를 기록한 뒤 루프 2를 시작했다.

## 순차 루프 2 — 수정된 화면의 접근성·좁은 폭·확대

**재검사:** 루프 1 결과를 실제 브라우저 320px, 200% page zoom, 두 조건 동시 적용으로 검사했다. Android는 1080px 화면에서 density 540으로 320dp, system font_scale 2.0으로 검사했다. 웹 키보드·접근성 트리·선택 상태·이름·focus, 긴 종점 이름, 텍스트 대비를 확인했다. Android 전체 글자 크기가 커진 상태에서 홈 검색 label과 app bar의 긴 종점명이 잘렸다. 웹 홈은 intrinsic grid 폭 때문에 320px/200%에서 scroll width 454px로 넘쳤다. 기존 Flutter 목록은 clock/search 고정 Column이 키보드와 큰 글씨에서 결과 영역을 줄였다.

**구현:** Flutter 검색 label을 필드 위에 두고, 상세의 전체 제목을 스크롤 본문에 넣었다. app bar에는 짧은 `시간표`를 쓴다. 두 목록은 공통 스크롤 Directory로 통합하고 검색·결과·빈 결과 초기화를 모두 스크롤할 수 있게 했다. 웹 grid의 최소 폭, header 줄바꿈, placeholder 대비, forced-colors focus를 보정했다. 네이티브 링크/버튼·checkbox와 `aria-pressed` 선택을 사용하고, SPA의 본문 focus와 상세 페이지 제목을 제공했다. 검색 복귀 시 쿼리를 복원한다. 연결 시간표로 이동할 때 선택 날짜와 출발 종점을 전달한다.

**재렌더/검증:** 웹 home/list/route/terminal 모두 320px/200%에서 horizontal overflow 0. 320px 창의 content scroll width는 scrollbar를 제외한 305px였다. 실제 키보드 Enter로 노선 진입, Space로 내일 선택, 3px teal focus 확인. 접근성 트리에 item-specific favorite 이름, 검색 label, 선택 상태 확인. Android 320dp/200%에서 긴 제목·검색 label·목록·키보드·스크롤 후 빈 결과 초기화를 렌더링했다. 기존 22개 테스트와 analyze/lint 통과. 새 3개 행동 테스트는 큰 글씨+키보드에서 검색 초기화, 종점→노선의 날짜/방향 전달을 검증한다. 테스트 스크롤/종점 개수 기대값을 바로잡은 후 모두 통과했다.

| Before | After | 실제 증거 |
| --- | --- | --- |
| 웹 320px/200% 가로 잘림 | grid/header reflow | `dist/qa/uiux-loop-2/web-home-320-200-before.png` → `web-home-320-200-after.png` |
| Android 검색 label 말줄임 | 외부 label 전체 표시 | `dist/qa/uiux-loop-2/flutter-home-320-200-before.png` → `flutter-home-320-200-after.png` |
| 긴 종점 app bar 말줄임 | 본문 전체 제목 | `dist/qa/uiux-loop-2/flutter-terminal-320-200-before.png` → `flutter-terminal-320-200-after.png`, `flutter-terminal-320-200-scroll.png` |
| 고정 clock/search 목록 | 스크롤 가능한 목록 | `dist/qa/uiux-loop-2/flutter-list-320-200-after.png`, `flutter-list-keyboard-200-after.png`, `flutter-list-keyboard-200-scrolled.png` |
| 확대 상세/목록 검사 | 가로 넘침 없음 | `dist/qa/uiux-loop-2/web-list-320-200-after.png`, `web-route-320-200-after.png`, `web-terminal-320-200-after.png` |
| 키보드 선택 검사 | focus와 선택 표시 | `dist/qa/uiux-loop-2/web-keyboard-focus.png` |

측정한 WCAG 2 대비(기존 light theme): ink/canvas **12.24:1**, muted/canvas **5.40:1**, muted/white **5.81:1**, note/white **7.55:1**, white/dark **14.42:1**, mint/dark **9.26:1**. placeholder의 기존 gray/white **2.54:1**을 muted/white **5.81:1**로 변경했다. focus/white **5.15:1**, focus/canvas **4.79:1**. 실제 브라우저 computed body 색이 `#17343d`/`#f5f7f6`임을 재확인했다. 계산 로그는 `/tmp/wonju-uiux-sol-20261028/contrast.json`.

루프 완료 후 progress를 갱신하고 루프 3을 시작했다.

## 순차 루프 3 — 장애 상태·회귀·최종 실행 파일

**재검사:** 로컬 브라우저 문서 안에서만 fetch/storage를 바꾸는 CDP fixture로 loading, API+snapshot 동시 실패, Retry 복구, API만 실패한 bundled fallback, favorite 저장 실패를 검사했다. 실제 offline 이벤트에서 기존 `온라인 시간표` 문구가 그대로 남는 문제를 확인했다. Android 네트워크를 끄고 재시작하여 정상 cache fallback과 원본 확인일을 확인했다. 상세에는 provenance가 없었다. 새 실패→재시도 테스트에서 Flutter `setState(() => _future = future)`가 Future를 반환하여 debug assertion을 일으키는 원인도 확인했다.

**구현:** 두 앱 모든 검색/시간표에 source/check date/refresh를 공통 표시한다. 웹 offline 이벤트를 듣고 연결 없음과 받은 데이터의 출처를 구분한다. Flutter는 `온라인에서 받은 시간표`/저장된 사본/내장 사본을 구분하며 실패 시 확인일을 현재로 바꾸지 않는다. Flutter favorite 쓰기를 직렬화해 빠른 연속 저장의 유실을 방지하고 오류는 닫을 수 있게 유지한다. 네 화면의 refresh setState를 동기 block으로 수정했다. 웹 상세 제목은 서버 metadata로 생성한다. 존재하지 않는 저장 항목만 남은 경우도 빈 favorite 안내를 표시한다.

**재렌더와 추가 회귀 수정:** 로컬 production build의 최종 종점 이동에서 `&day=tomorrow`가 query 없이 pathname에 붙는 구현 실수를 발견했다(`web-final-navigation-inspection.png`). `?day=tomorrow`로 고친 후 `pnpm check`와 전체 경로를 다시 실행했다. 최종 URL은 `/stops/횡성?day=tomorrow`, 다시 노선으로 이동한 선택은 **횡성 출발·내일**이었다. 홈 복귀 쿼리 `2-1`도 복원됐다. 이 실패 캡처는 의도적으로 남겼으며 최종 상태의 증거는 final-route/final-terminal 캡처다.

**최종 검증 결과:**

- `pnpm check`: lint 경고 0, 크롤러 외부 통신 없는 회귀, 데이터/버전 정합성, 운행일/KST/공휴일 회귀, crawler/Next production build 통과. 기존 snapshot 91개/64개 고유 노선 유지.
- `cd apps/flutter && flutter analyze --no-pub && flutter test --no-pub`: 분석 이슈 0, **30개 테스트 통과**. 기존 22개 + 큰 글씨 목록/종점 이동 3개 + 빠른 favorite 저장/재로드 1개 + home/route/stop/list loading/오류/재시도 4개.
- `scripts/test-schedules.ts`에 고유 노선 수/자연 정렬/공휴일 variant/양쪽 출발/KST absolute time/비시간 제외 회귀 추가.
- 최종 브라우저 320px flow와 1280px desktop 검사, 320px/200% 확대 가로 overflow 0. unnamed button 0, 검색 input label 확인. reduced-motion/forced-colors emulation에서 시스템 focus 색과 접근 가능한 controls 확인.
- 웹 완전 실패 fixture에서 Retry 후 4개 검색 결과 복구, API 실패 시 bundled source+2026-10-28 확인일, offline 이벤트 표시, favorite 실패 시 상태 보존/닫기 확인. fixture는 문서 재로드로 제거했다.
- `pnpm build:stores`: signed release APK/AAB 및 unsigned iOS archive 성공. Flutter 빌드는 순차 실행했다.
- 최종 release APK 설치·홈·노선·횡성/내일 선택·favorite 저장·강제 종료 후 재시작 유지 확인. 최종 APK 화면은 직접 열어 검사했다.
- Android font_scale **1.0**, density **420**(기본), Wi-Fi/mobile data **켜짐** 복원. 작업용 emulator를 종료했고 browser taskSpace131과 로컬 서버도 닫았다. 다른 앱/시뮬레이터는 수정하지 않았다.
- `git diff --check` 통과. 공개 `apps/site/src/shared/config/android-release.json` diff 없음(**1.0.2+3 유지**).

| Before | After | 실제 증거 |
| --- | --- | --- |
| loading/total outage 검사 | recovery 안내와 Retry 동작 | `dist/qa/uiux-loop-3/web-loading-before.png`, `web-error-before.png` (최종 구조에서도 같은 회복 동작 통과) |
| offline인데 online 문구 | 연결 상태·데이터 출처 분리 | `dist/qa/uiux-loop-3/web-offline-before.png` → `web-offline-after.png` |
| 상세 출처 미표시 | cache/원본 확인일 유지 | `dist/qa/uiux-loop-3/flutter-detail-offline-before.png` → `flutter-detail-offline-after.png`, `flutter-offline-after.png` |
| 장애/빈 결과/저장 실패 검사 | 직접 회복 가능한 상태 | `dist/qa/uiux-loop-3/web-fallback-after.png`, `web-favorite-error.png`, `web-missing-route.png`, `web-search-empty-after.png` |
| 최종 빌드에서 잘못된 날짜 링크 발견 | 날짜/종점 왕복 유지 | `dist/qa/uiux-loop-3/web-final-navigation-inspection.png` → `web-final-route-320.png`, `web-final-terminal-320.png` |
| 최종 signed runtime | 홈·상세·내일·재시작 favorite | `dist/qa/uiux-loop-3/flutter-final-release-home.png`, `flutter-final-release-route.png`, `flutter-final-release-tomorrow.png`, `flutter-final-release-favorites-restart.png` |
| desktop 최종 검사 | 목적 중심 검색 화면 | `dist/qa/uiux-loop-3/web-final-home-desktop.png` |

## 통합 발견 사항과 반영

아래는 현재 소스 위치다. 모두 이 작업에서 수정한 사항이며 severity는 수정 전 사용자 영향이다.

| Severity | Domain | Location | Before | After | Why |
| --- | --- | --- | --- | --- | --- |
| HIGH | Accessibility | `apps/site/src/features/schedules/Timetable.tsx:11` | pointer-only 회차 펼침 | native 링크·버튼·checkbox | 키보드로 동일한 과업 수행 |
| HIGH | Layout | `apps/site/src/app/globals.css:730` 부근 공통 grid 규칙 | 320px/200%에서 가로 잘림 | minmax(0,1fr), 최소 폭·header wrapping | 콘텐츠/조작 잘림 방지 |
| HIGH | Typography | `apps/flutter/lib/features/home/home_screen.dart:125`, `features/stops/stop_detail_screen.dart:89` | 확대 시 검색 label·종점명 잘림 | 외부 label, 전체 본문 제목 | 전체 의미에 접근 가능 |
| HIGH | UI | `apps/flutter/lib/features/home/home_screen.dart:40`, route:68, stop:65, directory:38 | refresh setState가 Future 반환 | 동기 setState block | 오류에서 재시도 가능 |
| HIGH | Writing | `apps/site/src/features/schedules/State.tsx:7`, `apps/flutter/lib/widgets/schedule_status.dart:4` | offline 데이터 출처 불명확 | 받은 출처·실패·원본 날짜 | 오래된 사본을 최신 연결로 오해하지 않음 |
| HIGH | UI | `apps/flutter/lib/data/favorites.dart:58` | 동시 쓰기가 서로 덮어씀 | 직렬화 | 저장 유실 방지 |
| HIGH | UI | `apps/site/src/features/schedules/Timetable.tsx:46` | 내일 이동 URL 구분자 오류 | 올바른 query와 왕복 재검증 | 종점 상세 진입 회귀 해소 |
| HIGH | Colors | `apps/site/src/app/globals.css`의 `input::placeholder` | 2.54:1 gray | 5.81:1 muted | 필드 예시 가독성 |
| MEDIUM | Layout | `apps/site/src/features/schedules/Directory.tsx:9`, `entities/bus/model/timetable.ts:8` | 요일별 91개 항목 | 64개 고유 노선 | 타려는 버스를 빠르게 찾음 |
| MEDIUM | Writing | `apps/flutter/lib/features/stops/stop_detail_screen.dart:184` | 원본 열의 출발/반대 분류 | 실제 종점·방면·출발 날짜 | 사용자의 출발 장소를 기준으로 이해 |
| MEDIUM | Layout | `apps/flutter/lib/features/directory/directory_screen.dart:53` | 고정 clock/search | 검색/결과 동시 스크롤 | 키보드/큰 글씨에서 결과 접근 |
| MEDIUM | Accessibility | `apps/site/src/features/schedules/Favorites.tsx:23`, `apps/flutter/lib/widgets/favorite_button.dart:16` | 이름 없는 대상 맥락 | item-specific 이름·pressed/selected | 반복 favorite 버튼 구분 |
| MEDIUM | UI | `apps/site/src/features/schedules/Timetable.tsx:31`, `apps/flutter/lib/features/stops/stop_detail_screen.dart:68` | 이동 시 맥락 초기화 | 날짜·출발 종점 유지 | 상세 화면 간 반복 선택 감소 |

## 스킬 적용 범위

| Skill / Domain | 실제 검사·반영 | 적용하지 않은 규칙/한계 |
| --- | --- | --- |
| better-interface | 전체 흐름을 3번 순차 검사, 영향별 통합표, 상태/폭별 증거 | diff-only 리뷰가 아닌 구현 요청. 검토 이관으로 중단하지 않음 |
| better-accessibility | native 요소, label/name/state, focus/keyboard, live status, 48px 버튼, loading 이름, forced colors | 음성 screen reader 전수검사는 미실행. modal/drag/media 신규 기능 없음 |
| better-layout | 과업 순서, 다음 출발 우선, 실제 방면, grid shrink, 제목 wrapping, scroll/keyboard 대응 | 한국어 LTR 앱으로 RTL 미검증. 새 반응형 체계/장식 추가 없음 |
| better-writing | 종점 출발 용어, 실시간 예측 오해 방지, empty 초기화/오류 retry, action label 일치 | 마케팅 voice 새로 만들지 않음 |
| better-typography | 200% label/제목 전체 표시, 줄바꿈, 모바일 input16px, 출발 숫자 tabular | 폰트/타입 시스템 교체 없음. 원본 시각의 6:50 표기는 유지 |
| better-colors | 실제 light token/표면의 WCAG 비율 계산, placeholder 대비 수정 | 별도 dark mode 추가 안 함. APCA/모든 OS 테마 conformance 주장 안 함 |
| better-ui | 상태/선택 cue, 기존 Card/Chip/별 아이콘, 중복 badge/과도한 hover·stagger 경로 제거 | 이미지 outline·새 모션/복잡한 overlay 규칙은 해당 없음 |
| emil-design-eng | 자주 쓰는 검색/목록에 즉시 피드백, page-load stagger/scale를 과업 경로에서 제거, 정적 선택 표시, Before/After 표 | 키보드 애니메이션/장식적 spring 추가 안 함. 실제 물리 기기 촉감 미검증 |
| brand | 기존 teal/ink·Material/SVG 유지, 독립 서비스와 종점 출발이라는 일관된 메시지 | 새 로고/캠페인/브랜드 가이드 생성 안 함 |
| ego-browser | 설치된 CLI 가이드 읽고 taskSpace131 하나에서 관찰→조작→재관찰 | 외부/운영 UI를 새 코드 검증에 대체 사용하지 않음 |

읽은 추가 reference: better-interface `review-format.md`, accessibility `focus-and-keyboard.md`/`motion-and-zoom.md`/`forms.md`/`screen-readers.md`, colors `contrast.md`, UI `surfaces.md`, typography `wrapping-and-punctuation.md`, brand `references/consistency-checklist.md`. 설치된 관련 UI 스킬 목록도 확인했으며 나머지는 중복 경로였다. 배너/이미지/영상/슬라이드 생성은 이 utility UI의 과업에 해당하지 않는다.

## 변경 파일과 산출물

이 worker의 UI 변경:

- Flutter: `lib/features/home/home_screen.dart`, `features/routes/{bus_detail_screen,bus_list_screen}.dart`, `features/stops/{stop_detail_screen,stops_screen}.dart`, 새 `features/directory/directory_screen.dart`, `data/favorites.dart`, `widgets/favorite_button.dart`, 새 `widgets/schedule_status.dart`.
- Flutter 테스트: 새 `test/directory_accessibility_test.dart`, `favorites_test.dart`, `load_recovery_test.dart`.
- Web: `src/app/page.tsx`, buses/stops 목록과 두 상세 page, `globals.css`, `widgets/Layout/ui/ClientLayout.tsx`, `entities/bus/api/loadBusData.ts`, 새 `entities/bus/model/timetable.ts`, 새 `features/schedules/{Directory,Favorites,State,Timetable}.tsx`, `data.ts`.
- 회귀/보고서: `scripts/test-schedules.ts`, 이 문서. 기존 coordinator의 나머지 변경은 이 worker의 변경으로 주장하지 않는다.

| 산출물 | 경로 | 실제 확인 |
| --- | --- | --- |
| APK | `dist/android/1.1.0/wonju-bus-1.1.0.apk` | aapt: com.hellodoing.wonjubus, versionCode4, versionName1.1.0, minSDK24/target36. apksigner 통과, zipalign 16KB 통과, 실제 설치·렌더 |
| AAB | `dist/android/1.1.0/wonju-bus-1.1.0.aab` | signed JAR 검증 통과. AAB manifest protobuf 직접 확인: package com.hellodoing.wonjubus, versionCode4, versionName1.1.0 |
| SHA-256 | `dist/android/1.1.0/SHA256SUMS.txt` | APK/AAB 모두 checksum 일치 |
| iOS archive | `dist/ios/1.1.0/Runner.xcarchive` | archive 내부 Info.plist의 ID/1.1.0/4 확인, unsigned, iOS15 |
| 빌드 상태 | `dist/ios/1.1.0/BUILD-INFO.json` | signed:false, uploadStatus:held-by-user |
| QA | `dist/qa/uiux-loop-{1,2,3}/` | 루프별 서로 다른 실제 캡처. 최종 release/runtime은 loop3의 final 파일 |

Android signer SHA-256: `8f2fda7c8c3a1b5f612231d7abe3e9208d35604aaf4cb607ffc9c3aff190cd8d`. AAB `jarsigner`는 `jar verified`이며 자체 서명/타임스탬프 없음 및 JarInputStream manifest 순서 경고를 출력했다. 스토어 수락을 검증한 결과는 아니다. iOS는 서명/IPA/실기기 설치를 수행하지 않았다.

최종 로그: `/tmp/wonju-uiux-sol-20261028/final-pnpm-check.log`, `final-flutter-analyze.log`, `final-flutter-test.log`, `final-store-build.log`. 공개 다운로드는 기존 **1.0.2+3**이며 로컬 `release.json`의 미공개 1.1.0 URL을 공개 웹 메타데이터에 쓰지 않았다.

## 남은 검증 한계와 판정

검사한 흐름에 남은 HIGH 문제는 관찰되지 않았다. **Approve — 위에 명시한 실행/상태/폭 범위에 한정**한다. 별도 coordinator의 독립 검토와 기존 스토어 제출 보류는 유지한다.

- 실제 TalkBack/VoiceOver 음성, 물리 Android/iPhone, 최종 iOS 화면은 검증하지 않았다. Android semantics/UI tree·웹 accessibility tree/키보드·자동 행동 테스트는 음성 검수를 대체하지 않는다.
- Flutter 완전 데이터 손실/loading/retry는 주입 repository widget 테스트로 검증했다. 실제 Android에서는 정상/캐시 offline 경로를 렌더링했다. 데이터 손상용 APK나 운영 장애를 만들지 않았다.
- 웹은 서비스 워커 기반 완전 오프라인 PWA가 아니다. 이미 받은 페이지/시간표의 offline 상태와 API 실패 fallback을 확인했으며, 완전 offline에서 새 페이지를 최초 로드하는 기능을 약속하지 않는다.
- 날짜/공휴일 규칙 회귀는 통과했으나 방학 자동 판별이나 실시간 출발/도착 보장은 추가하지 않았다.
- APK/AAB/iOS archive의 로컬 빌드/검증만 완료했다. 커밋·push·배포·업로드/스토어 승인을 주장하지 않는다.

## Coordinator 독립 확인

Sol 종료 코드 0과 세션 ID를 확인했다. 최종 웹 노선·종점 320px 화면과 Android release 홈 캡처를 직접 열어 검토했고, 데이터 출처와 날짜/방향 선택이 드러나는 구조를 확인했다. Timetable/공통 데이터 훅/즐겨찾기 저장 큐의 실제 코드를 검토했다. APK/AAB SHA-256, APK applicationId·version·SDK·서명을 별도 명령으로 재검증했으며 iOS archive 내부 bundle ID/버전/iOS15도 재확인했다. 최종 로그의 분석 이슈 0/Flutter30 tests와 pnpm check 성공을 확인했다. 공개 다운로드 메타데이터 변경 없음과 git diff --check 통과를 확인했다.

이번 개선은 코드·로컬 웹 빌드와 모바일 산출물까지 완료했다. 운영 웹 배포, 커밋·push, 스토어 업로드는 수행하지 않았다. 기존 https://wonjubus.hellodoing.com 연결은 유지된다.

## 운영 웹 배포 완료 — 2026-10-28 (NEW)

이 절은 위의 역사적 “운영 웹 미배포” 상태를 대체한다. 사용자 배포 요청에 따라 현재 검증된 작업 트리를 기존 `mason-a806/wonju-bus` 프로젝트에 공식 Vercel CLI로 배포했다. 기존 UI 검토 내용과 모바일 제출 보류는 유지한다.

- 배포 ID: `dpl_HDBf1fPDarK1A7vRBPHUEFkpLr6o`
- 고유 URL: https://wonju-5xoragoea-mason-a806.vercel.app
- 운영 URL: https://wonjubus.hellodoing.com
- 생성 시각: **2026-10-28 12:22:08 KST**. CLI 종료 코드 0 및 운영 도메인 `vercel inspect`의 **Ready / production** 확인(12:23 KST).
- 프로젝트 ID `prj_mX5LTpLPg2idCTp50UK5q4VtDROt`, Root Directory `apps/site` 확인. 배포를 위한 소스·환경변수·DNS·팀 설정 수정 없음.
- 기존 `pnpm check` 성공 로그를 근거로 배포했고, Vercel의 실제 Next.js production build도 성공했다. 관련 없는 Flutter 검사나 크롤링은 반복하지 않았다.

### 운영 확인 결과

- HTTPS `/`, `/buses`, `/stops`, `/api/schedules?meta=1`, `/api/schedules` 모두 HTTP 200. 전체 API의 시간표 파일 **91개**, metadata `routeCount: 91`, `checkedAt: 2026-10-28T02:20:43.265Z` 확인. 기존 `wonju-bus-mason.vercel.app` API도 HTTP 200.
- 운영 홈에 통합 검색과 **64개 정규 노선**이 표시된다. ego-browser TaskSpace **132**에서 검색 `2-1` → 2-1번 → 내일(2026-10-29)·횡성 출발 → 횡성 종점 → 2-1번 복귀를 실제 조작했다. 연결 URL의 `day=tomorrow`/`from=횡성`과 선택 상태, 내일 첫 출발 7:00 유지 확인.
- 320×800 viewport의 홈·노선 목록·종점 목록·종점 상세·노선 상세에서 가로 overflow 없음(`clientWidth = scrollWidth = 305`, 스크롤바 제외). 노선 상세는 CSS zoom 200%에서도 같은 결과. 이는 CSS 확대 검사이며 OS/브라우저 메뉴 확대 전체 검증을 의미하지 않는다. 320px 및 200% 캡처를 직접 열어 확인했다.
- QA 증거: `dist/qa/deployment-2026-10-28/`의 PNG, `browser-checks.json`, `http-checks.json`. 브라우저 TaskSpace는 `finish({keep:[]})`로 종료했다.
- 공개 APK 다운로드 표시·메타데이터는 **1.0.2+3** 유지. HelloDoing 조직 계정 준비 전 Apple/Play 업로드는 계속 **HELD**. GitHub Release 업로드, commit/push, production DB 변경 없음. 로컬 1.1.0+4 바이너리 변경 없음.

### 롤백 참조와 제한

배포 직전 운영 포인터: `dpl_F65sWG7HUn32yamJRF4Cxe6tEUEo`, https://wonju-ct3p74akk-mason-a806.vercel.app (Ready). 롤백은 실행하지 않았다. 원본 CLI 기록은 `/tmp/wonju-deploy-astra-20261028/rollback-inspect.txt`에 보관했다.

Vercel inspect는 이번 배포 함수 위치를 `iad1`로 보고했으며 기존 배포의 `sin1` 및 운영 문서의 설명과 다르다. 설정 변경 없이 배포했고 정상 응답을 확인했으며, 범위 밖 리전 변경은 하지 않았다. 이는 후속 확인 항목이며 이번 검사에서 운영 장애는 관찰되지 않았다.

실행 기록: `/tmp/wonju-deploy-astra-20261028/` (`deploy.log`, `ready-inspect.txt`, `project.txt`, `http-checks.json`, `progress.md`). 배포 worker 세션: `01a18086-dbbe-7730-9e87-7cbe1bbce1e6`. 이 배포 작업의 Git 관리 파일 변경은 이 보고서 추가뿐이다.
