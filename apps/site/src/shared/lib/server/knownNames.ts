import { neon } from '@neondatabase/serverless';
import { unstable_cache } from 'next/cache';
import bundled from '../../../../public/data/snapshot.json';
import { directory, routeKey } from '@/entities/bus/model/timetable';
import { BusData } from '@/entities/bus/model/types';

export interface KnownNames { routes: string[]; stops: string[] }

function namesOf(snapshot: Record<string, BusData>): KnownNames {
  const { stops } = directory(Object.entries(snapshot).map(([fileName, bus]) => ({ ...bus, fileName })));
  const routes = new Set(Object.entries(snapshot).map(([fileName, bus]) => routeKey({ ...bus, fileName })));
  return { routes: [...routes], stops: [...stops.keys()] };
}
const fromDatabase = unstable_cache(async () => {
  const [row] = await neon(process.env.DATABASE_URL!)`SELECT payload FROM schedule_snapshot WHERE id = 1`;
  if (!row?.payload) throw new Error('No schedule');
  return namesOf(row.payload as Record<string, BusData>);
}, ['known-names'], { revalidate: 300 });

/** 서버에서 존재하지 않는 노선·종점을 404로 응답하기 위한 이름 목록. DB를 읽지 못하면 내장 시간표를 씁니다. */
export async function loadKnownNames(): Promise<KnownNames> {
  if (process.env.DATABASE_URL) {
    try { return await fromDatabase(); } catch { /* Fall back to the bundled timetable. */ }
  }
  return namesOf(bundled as unknown as Record<string, BusData>);
}
