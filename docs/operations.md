# 운영·배포

## 환경변수

| 위치 | 이름 | 용도 |
| --- | --- | --- |
| Vercel Production / Development | `DATABASE_URL` | Vercel Marketplace Neon 서버 연결 |
| 로컬 `apps/site/.env.local` | `DATABASE_URL` | Next.js API 개발 |
| 크롤러 프로세스 환경 | `DATABASE_URL` | `crawl:publish`, `db:migrate` (정기 수집은 `scripts/collect-local.sh`가 `apps/site/.env.local`에서 읽음) |
| Flutter `--dart-define` | `BUS_DATA_URL` | 공용 API 전체 URL, 기본값은 운영 주소 |

`.env.example`에는 가짜 값만 둡니다. Next.js는 앱 디렉터리의 `.env.local`을 읽지만 크롤러는 자동으로 읽지 않습니다. 크롤러 실행 시 터미널/비밀 관리 도구에서 환경변수를 주입하세요. 키와 연결 문자열을 로그·커밋·클라이언트 번들에 넣지 않습니다.

## 웹 배포

1. `pnpm install --frozen-lockfile`과 `pnpm check` 실행
2. 변경을 커밋하고 `main`에 push
3. GitHub CI와 Vercel 배포 결과 확인
4. 운영 홈, 노선·종점 검색, `/api/schedules?meta=1` 확인

Vercel 설정: `mason-a806/wonju-bus`, Hobby, Root Directory `apps/site`, Next.js, API 리전 `sin1`. 필요할 때 루트에서 `vercel --prod`로 수동 배포할 수 있습니다. APK는 GitHub에서 내려받으며 Vercel에 바이너리를 올리지 않습니다.

## 시간표 갱신

```sh
# 오프라인 사본 갱신 (웹·Flutter)
pnpm crawl
# 운영 DB 게시 (DATABASE_URL 필요)
pnpm crawl:publish
# 최초 스키마 생성 (DATABASE_URL 필요)
pnpm db:migrate
# 정기 수집 수동 실행 (launchd 작업 즉시 실행)
launchctl kickstart gui/$(id -u)/com.hellodoing.wonjubus.collect
```

정기 수집은 GitHub Actions가 아니라 **국내 Mac의 launchd**에서 실행합니다. 원주시 ITS가 GitHub Actions 러너(해외 IP)의 연결을 거의 받지 않기 때문입니다(2026-10~11 주간 수집 8회 중 5회 실패, 2026-11-30 수동 실행 3회 모두 실패). 같은 시각 Mac에서는 정상 응답했습니다.

- 작업: `~/Library/LaunchAgents/com.hellodoing.wonjubus.collect.plist` → `scripts/collect-local.sh`
- 시각: 매일 09:00·15:00 KST. Mac이 잠자기 중이었다면 깨어난 뒤 한 번 실행됩니다. Mac이 꺼져 있던 시간의 수집은 건너뜁니다
- 실패 시 5분 간격으로 최대 3회 다시 수집하고, 그래도 실패하면 `check:freshness`로 운영 DB 확인일을 봅니다. 8일 이내면 "수집 실패" 알림, 넘으면 "갱신 지연" macOS 알림을 띄웁니다
- 로그: `~/Library/Logs/wonju-bus/collect.log`
- 앱·웹은 확인일이 10일을 넘으면 사용자에게 지연 안내를 표시합니다

LaunchAgent 설치(다른 Mac으로 옮길 때):

```sh
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.hellodoing.wonjubus.collect.plist
```

plist의 `ProgramArguments`는 `/bin/zsh <저장소>/scripts/collect-local.sh`, `StartCalendarInterval`은 9:00과 15:00입니다. 스크립트의 Node 경로(nvm)를 그 Mac에 맞게 확인하세요.

장애 시 수집 로그부터 확인합니다. ITS의 HTTP 주소, 세션/CSRF, 표 구조를 점검하세요. 실패를 숨기거나 부분 데이터로 정상 snapshot을 덮어쓰지 않습니다. 노선 수 급감 차단은 실제 노선 개편 여부를 확인한 후에만 기준을 조정합니다.

웹 코드 롤백과 Neon 데이터는 별개입니다. 웹 롤백으로 DB가 돌아가지는 않습니다. 이 서비스는 과거 snapshot 전체 이력을 별도로 저장하지 않습니다. 복구가 필요하면 정상 원본을 다시 수집·검증해 게시합니다.

## Android APK 릴리스

1.1.0+4부터 Android 앱 ID: `com.hellodoing.wonjubus`. 기존 공개 APK의 ID `com.portzone.wonjubus`와 별도 앱이므로 이전 앱 위의 업데이트가 아닙니다. Android 7.0 이상, 통합 ARM/ARM64/x86_64 APK를 제공합니다.

1. `apps/flutter/pubspec.yaml`의 버전 이름과 빌드 번호를 올립니다.
2. `pnpm crawl`로 내장 사본을 갱신합니다.
3. `cd apps/flutter`에서 `flutter analyze`, `flutter test`를 실행합니다.
4. 서명 설정을 준비한 뒤 루트에서 `pnpm build:apk`를 실행합니다.
5. `apksigner verify --print-certs`로 APK 서명, 에뮬레이터/기기에서 설치·실행 및 이전 버전에서 업데이트를 확인합니다.
6. Flutter·도구 변경을 먼저 커밋·push하고, 그 커밋을 대상으로 GitHub Release를 생성합니다.
7. `dist/android/<버전>/wonju-bus-<버전>.apk`와 `SHA256SUMS.txt`를 업로드합니다. 태그는 `android-v<버전>`입니다.
8. 공개 링크로 파일을 내려받아 체크섬을 비교합니다.
9. 공개 다운로드 확인 후 `node scripts/package-android-release.mjs --publish-metadata`로 `apps/site/src/shared/config/android-release.json`을 갱신하고 웹 변경을 커밋·push합니다. 운영 다운로드 버튼을 확인합니다.

예시(버전은 실제 생성 파일에 맞춥니다):

```sh
gh release create android-v1.0.2 dist/android/1.0.2/wonju-bus-1.0.2.apk dist/android/1.0.2/SHA256SUMS.txt --target main --title '원주버스 Android 1.0.2' --notes-file /tmp/release-notes.md
```

### 서명 키

현재 개발 머신의 키 원본은 `~/.config/wonju-bus/android/`에 있습니다. 다른 머신에서는 비밀 관리 경로로 키를 전달하고 `apps/flutter/android/key.properties`를 준비합니다.

```properties
storeFile=/absolute/private/path/release.jks
storePassword=PRIVATE_VALUE
keyPassword=PRIVATE_VALUE
keyAlias=wonju-bus
```

키와 `key.properties`는 Git에서 제외합니다. APK 업데이트 호환성을 위해 동일한 키를 보관·백업하세요. 릴리스 키가 없으면 빌드는 실패해야 하며 디버그 키로 대신 서명하지 않습니다. CI는 분석·테스트만 수행하고 공개 APK 서명·업로드는 위 절차로 진행합니다.

## 공휴일 자료 관리

웹·앱은 `/api/holidays`에서 공개 원본의 변경을 확인합니다. 서버와 클라이언트가 각각 6시간 캐시하므로 변경 반영까지 약 12시간 걸릴 수 있습니다. API 키는 없습니다. APK 릴리스 전 `pnpm holidays:sync`로 내장 자료도 갱신하고 `pnpm test:logic`을 실행합니다. 장애·연도 범위·방학 제한은 [운행일 계약](calendar-and-service.md)을 참고하세요.

## 스토어 준비 빌드와 제출 보류

2026-10-28 사용자 결정: HelloDoing 조직 명의로 출시할 예정이며, 계정 준비를 기다립니다. 개인 계정용 비공개 테스트, 기존 Portzone/개인 계정을 통한 등록·업로드는 진행하지 않습니다.

```sh
pnpm build:stores
```

Android APK와 AAB는 기존 전용 키로 서명해 `dist/android/<버전>/`에 보관합니다. iOS는 Xcode 27.1 기준 최소 iOS 15로 빌드하고, 조직 팀을 지정하지 않은 서명 전 `Runner.xcarchive`를 `dist/ios/<버전>/`에 보관합니다. 이 아카이브는 설치·제출용 IPA가 아닙니다. HelloDoing 조직 계정 준비 후 번들 ID 등록, 개발 팀·프로비저닝 지정, 서명 빌드·IPA 내보내기와 검증을 다시 수행합니다.

스토어 제출 시점에는 최신 데이터·버전 코드·SDK 요건을 다시 확인하고, 조직 정보, 개인정보 처리방침 URL, 지원 URL, 스크린샷, 콘텐츠 등급, 데이터 보안/개인정보 신고 및 원주시 ITS 데이터 사용 조건을 준비·확인합니다. 로컬 빌드가 이 절차의 완료나 스토어 승인을 뜻하지 않습니다.

## 홈페이지 도메인

`wonjubus.hellodoing.com`을 Vercel `wonju-bus` 프로젝트에 연결합니다. Cloudflare `hellodoing.com` 존에서 다음 레코드를 관리합니다.

| Type | Name | Target | Proxy | TTL |
| --- | --- | --- | --- | --- |
| CNAME | wonjubus | 4d420572e1a88709.vercel-dns-017.com | DNS only | Auto |

Vercel에서 권장한 프로젝트별 CNAME을 사용하며 네임서버는 Cloudflare에 유지합니다. 인증서는 Vercel이 발급·갱신합니다. 기존 Vercel 기본 도메인은 앱 API와 기존 APK의 호환 경로로 유지합니다. 확인: `vercel domains verify wonjubus.hellodoing.com --scope mason-a806`, 홈페이지와 `/api/schedules?meta=1` HTTPS 조회.
