import { neon } from '@neondatabase/serverless';

// 수집이 실패했을 때 운영 시간표가 얼마나 오래됐는지 확인합니다.
// 기준 일수 안이면 경고만 남기고 성공 처리해 매일 실패 알림이 쌓이지 않게 하고,
// 기준을 넘기면 실패시켜 GitHub 알림으로 사람이 확인하게 합니다.
const MAX_AGE_DAYS = Number(process.env.MAX_AGE_DAYS ?? 8);

async function main() {
  const connection = process.env.DATABASE_URL;
  if (!connection) throw new Error('DATABASE_URL이 필요합니다');
  const sql = neon(connection);
  const [row] =
    await sql`SELECT checked_at FROM schedule_snapshot WHERE id = 1`;
  if (!row) throw new Error('운영 시간표가 없습니다');
  const checkedAt = new Date(row.checked_at as string);
  const ageDays = (Date.now() - checkedAt.getTime()) / 86_400_000;
  const summary = `마지막 확인 ${checkedAt.toISOString()} (${ageDays.toFixed(1)}일 전)`;
  if (ageDays > MAX_AGE_DAYS) {
    console.error(`::error::시간표 확인이 ${MAX_AGE_DAYS}일을 넘었습니다. ${summary}`);
    process.exit(1);
  }
  console.log(`::warning::이번 수집은 실패했지만 기존 시간표가 아직 유효합니다. ${summary}`);
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
