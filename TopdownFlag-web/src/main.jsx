import { useSyncExternalStore } from 'react';
import { tr,language,changeLanguage,subscribe } from './locale.js';
import Play from './Play.jsx';
import { createRoot } from 'react-dom/client';
import '@fontsource/barlow-condensed/800.css';
import '@fontsource/be-vietnam-pro/400.css';
import '@fontsource/be-vietnam-pro/700.css';
import './styles.css';
import Landing from './Landing.jsx';
import { Account, PrivatePage } from './Account.jsx';
import { MatchDetail, Profile, SampleMatch } from './MatchHistory.jsx';
import { useApi } from './api.js';

function Header({ playing, user }) {
  return <header className="header">
    <nav className="wrap" aria-label={tr("Điều hướng chính")}>
      <a className="brand" href="/" aria-label={tr("TopdownFlag, trang chủ")}><span aria-hidden="true" />TOPDOWNFLAG</a>
      <div className="links">
        <select aria-label="Language / Ngôn ngữ" className="lang" value={language()} onChange={e=>changeLanguage(e.target.value)}><option value="en">EN</option><option value="vi">VI</option></select>
        <a href="/#outpost">{tr("Bối cảnh")}</a>
        <a href="/#cach-choi">{tr("Cách chơi")}</a>
        <a href={user ? '/profile' : '/login'}>{user ? tr("Hồ sơ") : tr("Đăng nhập")}</a>
        {playing ? <a className="outline header-action" href="/">{tr("Giới thiệu")}</a> : <a className="outline header-action" href="/play">{tr("Chơi ngay")} <span aria-hidden="true">→</span></a>}
      </div>
    </nav>
  </header>;
}

const path = window.location.pathname.replace(/\/$/, '') || '/';
const sampleMode = path === '/play' && new URLSearchParams(window.location.search).get('mode') === 'sample';
const matchId = /^\/matches\/([^/]+)$/.exec(path)?.[1];
function App() {
  const lang=useSyncExternalStore(subscribe,language);
  const titles = { '/play': tr("Chơi tại Outpost"), '/login': tr("Đăng nhập"), '/register': tr("Đăng ký"), '/profile': tr("Hồ sơ") };
const title = matchId ? tr("Kết quả trận") : sampleMode ? tr("Trận mẫu") : titles[path];
if (title) document.title = `${title} — TopdownFlag`;

  else document.title=lang==='en'?'TopdownFlag — Capture the Flag at Outpost':'TopdownFlag — Cướp cờ tại Outpost';
  document.querySelector('meta[name=description]').content=lang==='en'?'Explore Outpost and play TopdownFlag, a 2D capture the flag game in your browser.':'Khám phá Outpost và chơi TopdownFlag, game Cướp cờ 2D trên trình duyệt.';
  const session = useApi('/auth/session');
  const user = session.data;
  let content;
  if (sampleMode) content = <PrivatePage session={session}><SampleMatch /></PrivatePage>;
  else if (path === '/play') content = <Play key={user?.id ?? 'guest'} user={user} checking={session.loading} />;
  else if (path === '/profile') content = <PrivatePage session={session}><Profile user={user} /></PrivatePage>;
  else if (matchId) content = <PrivatePage session={session}><MatchDetail id={matchId} /></PrivatePage>;
  else if (path === '/login' || path === '/register') {
    content = <Account registration={path === '/register'} user={user} />;
  } else if (path==='/') content = <Landing />;
  else content=<main className="wrap account-page" id="noi-dung"><h1>404</h1><p>{lang==='en'?'Page not found':'Không tìm thấy trang'}</p><a href="/">TopdownFlag</a></main>;

  return <>
    <a className="skip-link" href="#noi-dung">{tr("Đến nội dung")}</a>
    <Header playing={path === '/play'} user={user} />
    {content}
    <footer className="wrap"><strong>TopdownFlag</strong><span>{tr("Đồ án 1 · UIT")}</span></footer>
  </>;
}

createRoot(document.getElementById('root')).render(<App />);
