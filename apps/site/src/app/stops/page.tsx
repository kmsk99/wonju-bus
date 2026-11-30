import { Suspense } from 'react';
import { Directory } from '@/features/schedules/Directory';
import { LoadState } from '@/features/schedules/State';

export const metadata = { title: '종점 찾기 · 원주버스' };
export default function StopsPage() {
  return <div className="schedule-page"><h1>종점 찾기</h1><Suspense fallback={<LoadState />}><Directory mode="stop" /></Suspense></div>;
}
