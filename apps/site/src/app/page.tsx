import { Suspense } from 'react';
import { Home } from '@/features/schedules/Home';
import { LoadState } from '@/features/schedules/State';

export default function HomePage() {
  return <Suspense fallback={<LoadState />}><Home /></Suspense>;
}
