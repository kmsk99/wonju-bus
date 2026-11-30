import { Suspense } from 'react';
import { Directory } from '@/features/schedules/Directory';
import { LoadState } from '@/features/schedules/State';

export const metadata = { title: '노선 찾기 · 원주버스' };
export default function BusListPage() {
  return <div className="schedule-page"><h1>노선 찾기</h1><Suspense fallback={<LoadState />}><Directory mode="route" /></Suspense></div>;
}
