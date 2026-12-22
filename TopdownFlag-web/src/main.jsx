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

const path = window.location.pathname.replace(/\/$/, '') || '/';
const sampleMode = path === '/play' && new URLSearchParams(window.location.search).get('mode') === 'sample';
const matchId = /^\/matches\/([^/]+)$/.exec(path)?.[1];
const titles = { '/play': 'Chơi tại Outpost', '/login': 'Đăng nhập', '/register': 'Đăng ký', '/profile': 'Hồ sơ' };
const title = matchId ? 'Kết quả trận' : sampleMode ? 'Trận mẫu' : titles[path];
if (title) document.title = `${title} — TopdownFlag`;

function App() {
  const session = useApi('/auth/session');
  const user = session.data;
  let content;
  if (sampleMode) content = <PrivatePage session={session}><SampleMatch /></PrivatePage>;
  else if (path === '/play') content = <Play user={user} checking={session.loading} />;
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
