# 원주버스 1.1.0+4 로컬 빌드

2026-10-28. Android·iOS 앱 ID는 `com.hellodoing.wonjubus`입니다. 사용자는 HelloDoing 조직 명의 출시를 기다리기로 했으므로 스토어 등록·업로드와 개인 계정용 비공개 테스트는 진행하지 않았습니다.

## 변경

- 홈에서 노선·종점을 바로 검색하고 필터링, 버스 번호 자연 정렬
- 즐겨찾기 저장·해제와 재시작 후 유지, 저장 실패 안내
- 노선 상세의 출발 종점·오늘/내일·남은 출발 선택, 다음 출발 우선 표시
- 운행일별 파일을 묶어 조회하고 양쪽 종점 시각을 독립된 출발로 계산
- 온라인·기기 캐시·내장 시간표 구분과 원본 확인일 표시
- 검색 디렉터리·시간표 계산·즐겨찾기·재시도 UI를 분리
- 종점 탭 전환 시 출발 재계산, 연결 노선 중복 제거, 좁은 화면 줄바꿈과 대기 배지 대비 보정
- iOS 15 최소 지원, Flutter의 UIScene 전환, CocoaPods 연결 및 이름을 표시하는 시작 화면
- 빌드 생성과 공개 다운로드 메타데이터 변경을 분리해 미공개 파일 링크 노출 방지

## 데이터

ITS 91개 시간표(고유 번호 64개)를 다시 수집·검증했습니다. 기존 snapshot과 내용은 같고 운영 DB의 `checked_at`만 2026-10-28로 갱신했습니다. 웹·Flutter 내장 사본과 공휴일 2025–2027 자료도 동기화했습니다. 수집 시각은 양쪽 `snapshot-meta.json`에 남깁니다. 새 기본 홈페이지는 `https://wonjubus.hellodoing.com`이며 DNS 설정은 [운영 문서](operations.md#홈페이지-도메인)에 있습니다.

## 산출물

| 종류 | 로컬 경로 | 상태 |
| --- | --- | --- |
| Android APK | `dist/android/1.1.0/wonju-bus-1.1.0.apk` | 전용 키 서명, 설치 가능 |
| Android AAB | `dist/android/1.1.0/wonju-bus-1.1.0.aab` | 전용 키 서명, 업로드 보류 |
| iOS archive | `dist/ios/1.1.0/Runner.xcarchive` | 서명 전, 조직 계정 준비 후 IPA 생성 필요 |
| Android SHA-256 | `dist/android/1.1.0/SHA256SUMS.txt` | APK·AAB 검증 |
| 화면 캡처 | `dist/qa/` | Android 홈·상세·오프라인, iOS 홈 |

`pnpm build:stores`로 다시 생성합니다. 기존 `com.portzone.wonjubus`와 별도 앱입니다. 기존 공개 APK 다운로드 정보와 GitHub Release는 변경하지 않았습니다. 코드 변경은 현재 작업 트리에 있고 커밋·push하지 않았습니다.

## 검증

- `pnpm check`: 웹 lint, 크롤러 재시도·세션·부분 응답 회귀 검사, 운행일·데이터 정합성, TypeScript·Next.js 빌드 통과
- `flutter analyze --no-pub`: 오류·경고 없음
- `flutter test --no-pub`: 22개 통과. 320px·100/200% 글자 크기의 홈 검색·빈 결과·초기화, 노선 상세 날짜·방향·전체 시간 선택, 종점 상세, 운행일·공휴일·KST·양방향 출발·오프라인 대체와 확인일 유지 포함
- APK 설치·실행, 홈→노선 상세, 즐겨찾기 저장과 재시작 후 유지 확인
- Android 비행기 모드에서 캐시 시간표와 원본 확인일 유지 확인, 종료 후 비행기 모드 복원
- APK 서명·ZIP 16KB 정렬, AAB JAR 서명·arm64 ELF 16KB 정렬, SHA-256 통과
- iOS 디바이스 archive 및 시뮬레이터 빌드 성공, 독립된 iPhone 17/iOS 26.4 시뮬레이터에서 홈 렌더링과 온라인 시간표 표시 확인
- `wonjubus.hellodoing.com`: Cloudflare CNAME 저장, Vercel 도메인 검증·인증서 발급 완료. HTTPS 홈페이지·시간표 API 200, HTTP→HTTPS 308 확인
- 실제 물리 기기 검수와 스토어 승인 검증은 수행하지 않음
