'use client';
import { useState } from 'react';
import androidRelease from '@/shared/config/android-release.json';
import { Directory } from './Directory';
import { FavoriteCards } from './FavoriteCards';

/** 한 줄 앱 안내. 버전·주소는 공개 APK 메타데이터에서만 읽습니다. */
function AppLine() {
  const [help, setHelp] = useState(false);
  return <div className="app-line">
    <p>
      <a href={androidRelease.url}>Android 앱 받기</a>
      <span> · v{androidRelease.version} · 약 {Math.round(androidRelease.sizeBytes / 1_000_000)}MB · </span>
      <button type="button" aria-expanded={help} onClick={() => setHelp(v => !v)}>설치 방법</button>
    </p>
    {help && <p className="app-help">내려받은 APK 파일을 열어 설치하세요. 휴대폰이 요청하면 이 브라우저의 앱 설치를 허용해 주세요. Android {androidRelease.minimumAndroid} 이상이며 iPhone에서는 웹사이트를 이용할 수 있어요.</p>}
  </div>;
}

export function Home() {
  const [active, setActive] = useState(false);
  return <div className="home-flow">
    <h1 className="visually-hidden">원주버스 종점 출발 시간표</h1>
    {!active && <FavoriteCards />}
    <Directory mode="all" onActiveChange={setActive} />
    {!active && <AppLine />}
  </div>;
}
