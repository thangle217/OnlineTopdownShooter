import React, { useRef, useState } from 'react';
import { createRoot } from 'react-dom/client';
import '@fontsource/barlow-condensed/800.css';
import '@fontsource/be-vietnam-pro/400.css';
import '@fontsource/be-vietnam-pro/700.css';
import outpost from './outpost.jpg';
import './styles.css';
import Landing from './Landing.jsx';
import { Account, loginLink, PrivatePage } from './Account.jsx';
import { MatchDetail, Profile, SampleMatch } from './MatchHistory.jsx';
import { useApi } from './api.js';

const keys = [
  ['WASD', 'Di chuyển'],
  ['Chuột', 'Ngắm và bắn'],
  ['R', 'Nạp đạn'],
  ['F', 'Nhặt hoặc nộp cờ'],
  ['G', 'Thả cờ'],
];

function Header({ playing, user }) {
  return <header className="header">
    <nav className="wrap" aria-label="Điều hướng chính">
      <a className="brand" href="/" aria-label="TopdownFlag, trang chủ"><span aria-hidden="true" />TOPDOWNFLAG</a>
      <div className="links">
        <a href="/#outpost">Bối cảnh</a>
        <a href="/#cach-choi">Cách chơi</a>
        <a href={user ? '/profile' : '/login'}>{user ? 'Hồ sơ' : 'Đăng nhập'}</a>
        {playing ? <a className="outline header-action" href="/">Giới thiệu</a> : <a className="outline header-action" href="/play">Chơi ngay <span aria-hidden="true">→</span></a>}
      </div>
    </nav>
  </header>;
}

function Play({ user }) {
  const [state, setState] = useState('idle');
  const [attempt, setAttempt] = useState(0);
  const [fullscreenError, setFullscreenError] = useState(false);
  const stage = useRef(null);
  const frame = useRef(null);
  const timeout = useRef(null);

  React.useEffect(() => {
    function receive(event) {
      if (event.origin !== window.location.origin || event.source !== frame.current?.contentWindow) return;
      if (event.data?.type === 'topdownflag:ready') {
        clearTimeout(timeout.current);
        setState('playing');
        frame.current?.focus();
      }
      if (event.data?.type === 'topdownflag:error') {
        clearTimeout(timeout.current);
        setState('error');
      }
    }
    window.addEventListener('message', receive);
    return () => {
      clearTimeout(timeout.current);
      window.removeEventListener('message', receive);
    };
  }, []);

  async function start() {
    clearTimeout(timeout.current);
    setState('checking');
    try {
      const response = await fetch('/api/game');
      if (!response.ok || !(await response.json()).available) throw new Error();
      timeout.current = setTimeout(() => setState('error'), 90000);
      setAttempt(value => value + 1);
      setState('loading');
    } catch {
      setState('error');
    }
  }

  async function fullscreen() {
    setFullscreenError(false);
    try {
      if (document.fullscreenElement) await document.exitFullscreen();
      else await stage.current.requestFullscreen();
    } catch {
      setFullscreenError(true);
    }
  }

  return <main id="noi-dung" className="wrap play-page">
    <a className="back" href="/">← Giới thiệu game</a>
    <div className="play-title"><div><p className="eyebrow"><span /> Cướp cờ · Đấu với bot</p><h1>Outpost</h1></div><p className="device">Bàn phím + chuột</p></div>
    <div className="play-grid">
      <section className="player" ref={stage} aria-label="Khung chơi TopdownFlag">
        <div className="screen" style={{ '--outpost': `url(${outpost})` }}>
          {(state === 'playing' || state === 'loading') && <iframe key={attempt} ref={frame} src="/game/index.html" title="TopdownFlag Web Demo" allow="fullscreen" />}
          {state !== 'playing' && <div className="cover">
            {state === 'error' && <p role="alert">Demo chưa tải được. Hãy thử lại.</p>}
            {state === 'checking' || state === 'loading'
              ? <p role="status">Đang tải Outpost…</p>
              : <button className="button" onClick={start}>{state === 'error' ? 'Thử lại' : 'Chơi thử'} <span aria-hidden="true">▶</span></button>}
          </div>}
        </div>
        <div className="player-bar">
          <span>{fullscreenError ? 'Trình duyệt chưa mở được toàn màn hình.' : state === 'playing' ? 'Bấm vào khung game để điều khiển' : 'TopdownFlag Web Demo'}</span>
          <div className="player-actions">
            {state === 'playing' && <button className="outline" onClick={start}>Chơi lại</button>}
            <button className="outline" onClick={fullscreen}>⛶ Toàn màn hình</button>
          </div>
        </div>
      </section>
      <aside className="sidebar">
        <section><h2>Mục tiêu</h2><p>Mang cờ đội Đỏ về vòng nộp của đội Xanh. Đứng yên và giữ F trong 5 giây để ghi điểm.</p></section>
        <section><h2>Phím nhanh</h2><dl>{keys.map(([key, action]) => <div key={key}><dt><kbd>{key}</kbd></dt><dd>{action}</dd></div>)}</dl><a href="/#cach-choi">Xem hướng dẫn đầy đủ ↗</a></section>
        <section><h2>Lịch sử trận</h2><p>Thử lưu kết quả bằng một trận mẫu.</p>
          <a href={user ? '/play?mode=sample' : loginLink('/play?mode=sample')}>{user ? 'Chạy trận mẫu →' : 'Đăng nhập để thử →'}</a>
        </section>
      </aside>
    </div>
  </main>;
}

const path = window.location.pathname.replace(/\/$/, '') || '/';
const sampleMode = path === '/play' && new URLSearchParams(window.location.search).get('mode') === 'sample';
const matchId = /^\/matches\/([^/]+)$/.exec(path)?.[1];
const titles = { '/play': 'Chơi tại Outpost', '/login': 'Đăng nhập', '/register': 'Đăng ký', '/profile': 'Hồ sơ' };
const title = matchId ? 'Kết quả trận' : sampleMode ? 'Trận mẫu' : titles[path];
if (title) document.title = `${title} — TopdownFlag`;

function App() {
  const session = useApi('/auth/me');
  const user = session.data;
  let content;
  if (sampleMode) content = <PrivatePage session={session}><SampleMatch /></PrivatePage>;
  else if (path === '/play') content = <Play user={user} />;
  else if (path === '/profile') content = <PrivatePage session={session}><Profile user={user} /></PrivatePage>;
  else if (matchId) content = <PrivatePage session={session}><MatchDetail id={matchId} /></PrivatePage>;
  else if (path === '/login' || path === '/register') {
    content = <Account registration={path === '/register'} user={user} />;
  } else content = <Landing />;

  return <>
    <a className="skip-link" href="#noi-dung">Đến nội dung</a>
    <Header playing={path === '/play'} user={user} />
    {content}
    <footer className="wrap"><strong>TopdownFlag</strong><span>Đồ án 1 · UIT</span></footer>
  </>;
}

createRoot(document.getElementById('root')).render(<App />);
