# 원주버스 Flutter 앱

웹과 같은 시간표를 제공하는 Flutter 앱입니다. Android APK를 홈페이지와 GitHub Releases에서 배포합니다. iOS 아카이브와 Play용 AAB를 로컬 빌드할 수 있습니다. 스토어 등록·업로드는 HelloDoing 조직 계정 준비 후에 진행합니다.

## 개발

검증 SDK는 루트 `.flutter-version`의 Flutter 3.44.9입니다. Dart SDK 요구사항은 `pubspec.yaml`을 따릅니다.

```sh
cd apps/flutter
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d <장치-ID>
flutter run -d chrome
```

## 데이터

`lib/data/schedule_source.dart`가 `/api/schedules`를 최대 8초 동안 조회하고 검증한 정상 응답을 기기에 저장합니다. 실패하면 마지막 정상 캐시, 그다음 `assets/data/snapshot.json`을 사용합니다. `bus_repository.dart`는 이를 화면용 모델로 변환합니다.

API 주소를 바꾸려면 다음처럼 전체 URL을 지정합니다. DB 연결 문자열을 앱에 넣지 않습니다.

```sh
flutter run --dart-define=BUS_DATA_URL=https://wonju-bus-mason.vercel.app/api/schedules
```

정기 시간표 변경은 앱 재설치 없이 다음 시작 시 가져옵니다. 내장 오프라인 사본은 루트의 `pnpm crawl` 실행 후 새 APK에 포함됩니다.

## 빌드와 배포

```sh
# 저장소 루트: APK 빌드 + 로컬 릴리스 파일 생성
pnpm build:apk
# APK + AAB + 서명 전 iOS xcarchive
pnpm build:stores
# 이 디렉터리: Flutter 웹 검증용 빌드
flutter build web
```

Android 빌드는 `android/key.properties`와 전용 서명 키가 필요합니다. 앱 ID는 `com.hellodoing.wonjubus`이며 Android 7.0 이상을 지원합니다. 1.1.0+4부터 새 앱 ID를 사용하므로 기존 `com.portzone.wonjubus` 설치와 별도 앱입니다. 새 앱 ID 안에서 업데이트할 때는 같은 서명 키를 사용하고 빌드 번호를 올립니다. iOS는 Xcode 27 기준 최소 iOS 15이며 조직 팀을 아직 지정하지 않았습니다.

[APK 릴리스 절차](../../docs/operations.md#android-apk-릴리스)를 따르세요. 키·비밀번호·APK는 Git에서 제외합니다.

## 검증

테스트는 API 정상 응답·캐시·내장 데이터 대체와 원본 확인일 보존, 잘못된 시간표 거부, 실제 내장 snapshot, 320px 화면과 200% 글자 크기를 확인합니다. 기기 설치·실행 검증은 별도로 수행합니다. 공휴일·운행일·자정·비고 제한 회귀 테스트도 실행합니다. 검색 정규화(번/버스·전각·하이픈·초성·별칭)는 내장 시간표로, 남은 시간 경계와 운행 구분 라벨, 즐겨찾기 v1→v2 이전, 홈 즐겨찾기 카드, 다크 테마는 단위·위젯 테스트로 확인합니다. 시스템 다크 모드를 따르며 색은 `lib/theme/app_theme.dart`의 토큰만 사용합니다. 방학 등 현재 제약은 [지원 범위](../../docs/status.md)를 참고하세요.
