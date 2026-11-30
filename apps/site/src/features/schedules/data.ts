'use client';
import { useEffect, useState } from 'react';
import { loadAllBusData, scheduleStatus, invalidateSchedules } from '@/entities/bus/api/loadBusData';
import { BusData } from '@/entities/bus/model/types';

export function useSchedules() {
  const [buses, setBuses] = useState<BusData[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(false);
  const [attempt, setAttempt] = useState(0);
  useEffect(() => {
    let active = true;
    setLoading(true); setError(false);
    loadAllBusData().then(data => { if (active) setBuses(data); })
      .catch(() => { if (active) setError(true); })
      .finally(() => { if (active) setLoading(false); });
    return () => { active = false; };
  }, [attempt]);
  return { buses, loading, error, status: scheduleStatus(), retry: () => { invalidateSchedules(); setAttempt(n => n + 1); } };
}
export function useNow() {
  const [now, setNow] = useState<Date | null>(null);
  useEffect(() => {
    const update = () => setNow(new Date()); update();
    const timer = setInterval(update, 30000);
    window.addEventListener('focus', update);
    return () => { clearInterval(timer); window.removeEventListener('focus', update); };
  }, []);
  return now;
}
