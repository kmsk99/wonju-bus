#!/bin/zsh
# 원주시 ITS 시간표를 이 Mac에서 수집해 Neon에 게시합니다.
# 정기 수집은 2026-12-09부터 미니PC firebat의 systemd 타이머가 맡습니다(docs/architecture.md).
# 이 스크립트는 firebat이 멈췄을 때 Mac에서 수동으로 돌리는 예비 경로입니다.
# DATABASE_URL은 apps/site/.env.local에서 읽고 출력하지 않습니다.
set -u
ROOT=${0:A:h:h}
LOG_DIR="$HOME/Library/Logs/wonju-bus"
mkdir -p "$LOG_DIR"
exec >>"$LOG_DIR/collect.log" 2>&1
echo "=== $(date '+%Y-%m-%d %H:%M:%S %Z') 수집 시작"

export PATH="$HOME/.nvm/versions/node/v24.14.1/bin:/opt/homebrew/bin:/usr/bin:/bin:$PATH"
export NODE_NO_WARNINGS=1
DATABASE_URL=$(grep -E '^DATABASE_URL=' "$ROOT/apps/site/.env.local" | head -1 | cut -d= -f2- | sed -e 's/^"//' -e 's/"$//')
if [[ -z "$DATABASE_URL" ]]; then
  echo "DATABASE_URL을 찾지 못했습니다"
  osascript -e 'display notification "DATABASE_URL을 찾지 못했습니다" with title "원주버스 수집 실패"'
  exit 1
fi
export DATABASE_URL
cd "$ROOT" || exit 1

notify() { osascript -e "display notification \"$2\" with title \"$1\"" >/dev/null 2>&1 || true; }

for attempt in 1 2 3; do
  if pnpm crawl:publish; then
    echo "=== 성공 ($attempt회째)"
    exit 0
  fi
  echo "수집 ${attempt}/3회 실패"
  (( attempt < 3 )) && sleep 300
done

# 세 번 모두 실패: 운영 시간표가 얼마나 오래됐는지 확인하고 알립니다.
if pnpm --filter @wonju-bus/crawl check:freshness; then
  notify "원주버스 수집 실패" "기존 시간표는 아직 유효합니다. 로그: ~/Library/Logs/wonju-bus/collect.log"
else
  notify "원주버스 시간표 갱신 지연" "8일 넘게 갱신되지 않았습니다. 로그를 확인하세요"
fi
exit 1
