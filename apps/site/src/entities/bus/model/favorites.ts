/** `from`은 노선 즐겨찾기에서 마지막으로 본 출발 종점입니다. 이전 형식({kind, name})과 호환됩니다. */
export type Saved = { kind: 'route' | 'stop'; name: string; from?: string };

export function parseFavorites(value: unknown): Saved[] {
  if (!Array.isArray(value)) return [];
  const seen = new Set<string>();
  const result: Saved[] = [];
  for (const x of value) {
    if (!x || (x.kind !== 'route' && x.kind !== 'stop') || typeof x.name !== 'string') continue;
    const id = `${x.kind}:${x.name}`;
    if (seen.has(id)) continue;
    seen.add(id);
    result.push(x.kind === 'route' && typeof x.from === 'string' && x.from ? { kind: 'route', name: x.name, from: x.from } : { kind: x.kind, name: x.name });
  }
  return result;
}
