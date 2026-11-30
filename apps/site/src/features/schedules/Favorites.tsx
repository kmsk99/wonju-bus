'use client';
import { createContext, useCallback, useContext, useEffect, useRef, useState } from 'react';
import { routeTitle } from '@/entities/bus/model/format';
import { parseFavorites, Saved } from '@/entities/bus/model/favorites';

export type { Saved };

type Kind = Saved['kind'];
type FavoritesApi = {
  saved: Saved[];
  loaded: boolean;
  toggle: (kind: Kind, name: string, from?: string) => void;
  rememberFrom: (name: string, from: string) => void;
};
const Context = createContext<FavoritesApi>({ saved: [], loaded: false, toggle: () => {}, rememberFrom: () => {} });
const KEY = 'wonju:favorites';

export function FavoritesProvider({ children }: { children: React.ReactNode }) {
  const [saved, setSaved] = useState<Saved[]>([]);
  const [loaded, setLoaded] = useState(false);
  const [error, setError] = useState(false);
  const current = useRef<Saved[]>([]);
  useEffect(() => {
    try {
      current.current = parseFavorites(JSON.parse(localStorage.getItem(KEY) ?? '[]'));
      setSaved(current.current);
    } catch { /* An unreadable preference must not block timetable search. */ }
    setLoaded(true);
  }, []);
  const commit = useCallback((next: Saved[]) => {
    try { localStorage.setItem(KEY, JSON.stringify(next)); current.current = next; setSaved(next); setError(false); }
    catch { setError(true); }
  }, []);
  const toggle = useCallback((kind: Kind, name: string, from?: string) => {
    const list = current.current;
    commit(list.some(x => x.kind === kind && x.name === name)
      ? list.filter(x => x.kind !== kind || x.name !== name)
      : [...list, from && kind === 'route' ? { kind, name, from } : { kind, name }]);
  }, [commit]);
  const rememberFrom = useCallback((name: string, from: string) => {
    const list = current.current;
    if (!list.some(x => x.kind === 'route' && x.name === name && x.from !== from)) return;
    commit(list.map(x => (x.kind === 'route' && x.name === name ? { ...x, from } : x)));
  }, [commit]);
  return <Context.Provider value={{ saved, loaded, toggle, rememberFrom }}>{children}<div role="status">{error && <div className="save-error">즐겨찾기를 저장하지 못했어요. 브라우저 저장 공간을 확인하고 다시 시도하세요.<button onClick={() => setError(false)}>닫기</button></div>}</div></Context.Provider>;
}
export const useFavorites = () => useContext(Context);
export function FavoriteButton({ kind, name, from }: { kind: Kind; name: string; from?: string }) {
  const { saved, toggle } = useFavorites();
  const selected = saved.some(x => x.kind === kind && x.name === name);
  const label = `${kind === 'route' ? routeTitle(name) : name} 즐겨찾기 ${selected ? '해제' : '저장'}`;
  return <button type="button" className="icon-button favorite-button" aria-label={label} aria-pressed={selected} onClick={() => toggle(kind, name, from)}><svg width="24" height="24" viewBox="0 0 24 24" fill={selected ? 'currentColor' : 'none'} stroke="currentColor" strokeWidth="2" aria-hidden="true"><path d="m12 3 2.8 5.7 6.3.9-4.6 4.4 1.1 6.3L12 17.3l-5.6 3 1.1-6.3L3 9.6l6.2-.9Z" /></svg></button>;
}
