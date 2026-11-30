import { notFound } from 'next/navigation';
import { Suspense } from 'react';
import { Timetable } from '@/features/schedules/Timetable';
import { LoadState } from '@/features/schedules/State';
import { routeTitle } from '@/entities/bus/model/format';
import { loadKnownNames } from '@/shared/lib/server/knownNames';

type Props = { params: Promise<{ routeNumber: string }> };
const decode = (value: string) => { try { return decodeURIComponent(value); } catch { return value; } };

export async function generateMetadata({ params }: Props) {
  const name = decode((await params).routeNumber);
  const { routes } = await loadKnownNames();
  return { title: routes.includes(name) ? `${routeTitle(name)} 시간표 · 원주버스` : '찾을 수 없는 노선 · 원주버스' };
}
export default async function BusDetailPage({ params }: Props) {
  const name = decode((await params).routeNumber);
  if (!(await loadKnownNames()).routes.includes(name)) notFound();
  return <Suspense fallback={<LoadState />}><Timetable key={name} kind="route" name={name} /></Suspense>;
}
