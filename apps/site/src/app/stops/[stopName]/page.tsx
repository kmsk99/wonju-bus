import { notFound } from 'next/navigation';
import { Suspense } from 'react';
import { Timetable } from '@/features/schedules/Timetable';
import { LoadState } from '@/features/schedules/State';
import { loadKnownNames } from '@/shared/lib/server/knownNames';

type Props = { params: Promise<{ stopName: string }> };
const decode = (value: string) => { try { return decodeURIComponent(value); } catch { return value; } };

export async function generateMetadata({ params }: Props) {
  const name = decode((await params).stopName);
  const { stops } = await loadKnownNames();
  return { title: stops.includes(name) ? `${name} 출발 시간표 · 원주버스` : '찾을 수 없는 종점 · 원주버스' };
}
export default async function StopDetailPage({ params }: Props) {
  const name = decode((await params).stopName);
  if (!(await loadKnownNames()).stops.includes(name)) notFound();
  return <Suspense fallback={<LoadState />}><Timetable key={name} kind="stop" name={name} /></Suspense>;
}
