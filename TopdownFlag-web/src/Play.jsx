import { useEffect, useRef, useState } from 'react';
import { api, errorMessage } from './api.js';
import { loginLink } from './Account.jsx';
import outpost from './outpost.jpg';

const keys = [
  ['WASD', 'Di chuyển'], ['Chuột', 'Ngắm và bắn'], ['1–5', 'Đổi trang bị'],
  ['R', 'Nạp đạn'], ['F', 'Nhặt hoặc nộp cờ'], ['G', 'Thả cờ'], ['E', 'Nhận thưởng'],
  ['M', 'Bản đồ'], ['Tab', 'Bảng điểm'], ['Esc', 'Cài đặt'],
];

function validResult({ blueScore, redScore, durationSeconds }) {
  return [blueScore, redScore].every(value => Number.isInteger(value) && value >= 0 && value <= 5)
    && Number.isInteger(durationSeconds) && durationSeconds >= 0 && durationSeconds <= 600;
}

function currentAccount() {
  return api('/auth/session', { signal: AbortSignal.timeout(15000) });
}

function EndScreen({ round, playAgain }) {
  const { score, account, matchId } = round;
  const [state, setState] = useState(account ? 'saving' : 'guest');
  const [message, setMessage] = useState('');
  const [revision, setRevision] = useState(0);

  useEffect(() => {
    if (!account) return;
    const controller = new AbortController();
    async function save() {
      try {
        const current = await currentAccount();
        if (controller.signal.aborted) return;
        if (current?.id !== account.id) {
          setState('login');
          setMessage('Đăng nhập lại bằng tài khoản đã bắt đầu trận này.');
          return;
        }
        const saved = await api('/matches/' + matchId + '/result', {
          method: 'PUT', body: score,
          signal: AbortSignal.any([controller.signal, AbortSignal.timeout(15000)]),
        });
        if (!controller.signal.aborted) window.location.assign('/matches/' + saved.id);
      } catch (error) {
        if (controller.signal.aborted) return;
        setState(error.status === 401 ? 'login' : 'failed');
        setMessage(errorMessage(error));
      }
    }
    save();
    return () => controller.abort();
  }, [account, matchId, score, revision]);

  function retry() {
    setState('saving');
    setMessage('');
    setRevision(value => value + 1);
  }

  async function login(event) {
    event.preventDefault();
    const values = new FormData(event.currentTarget);
    try {
      const user = await api('/auth/login', {
        method: 'POST',
        body: { email: account.email, password: values.get('password') },
      });
      if (user.id === account.id) retry();
      else setMessage('Hãy dùng tài khoản ban đầu.');
    } catch (error) {
      setMessage(errorMessage(error));
    }
  }

  const { blueScore, redScore, durationSeconds } = score;
  return <div className="cover match-end">
    <strong>{blueScore === redScore ? 'Hòa' : blueScore > redScore ? 'Đội xanh thắng' : 'Đội đỏ thắng'}</strong>
    <div className="round-score"><b>{blueScore}</b> – <b>{redScore}</b></div>
    <span>Outpost · {Math.floor(durationSeconds / 60)}:{String(durationSeconds % 60).padStart(2, '0')}</span>
    {state === 'saving' && <p role="status">Đang lưu kết quả…</p>}
    {message && <p role="alert">{message}</p>}
    {state === 'guest' && <>
      <button className="button" onClick={playAgain}>Chơi lại</button>
      <a href={loginLink()}>Đăng nhập để lưu các trận sau →</a>
    </>}
    {state === 'login' && <form className="rejoin" onSubmit={login}>
      <input type="email" value={account.email} aria-label="Email" autoComplete="username" readOnly />
      <input type="password" name="password" aria-label="Mật khẩu" placeholder="Mật khẩu" required autoComplete="current-password" />
      <button className="button">Đăng nhập và lưu</button>
    </form>}
    {state === 'failed' && <button className="button" onClick={retry}>Thử lưu lại</button>}
  </div>;
}

export default function Play({ user, checking }) {
  const [state, setState] = useState('idle');
  const [failure, setFailure] = useState('');
  const [fullscreenError, setFullscreenError] = useState(false);
  const [round, setRound] = useState(null);
  const stage = useRef(null);
  const frame = useRef(null);
  const active = useRef(null);

  useEffect(() => {
    function focusGame() {
      if (active.current?.phase !== 'playing') return;
      // Focusing only the iframe leaves Tab on the surrounding web page in Chrome.
      const canvas = frame.current?.contentDocument?.getElementById('canvas');
      canvas?.focus({ preventScroll: true });
    }
    function receive(event) {
      if (event.origin !== window.location.origin || !frame.current || event.source !== frame.current.contentWindow) return;
      const current = active.current;
      const data = event.data;
      if (!current || data?.version !== 1) return;
      if (data.type === 'topdownflag:error') {
        current.fail('Không tải được game. Hãy kiểm tra trình duyệt và thử lại.');
        return;
      }
      if (data.type === 'topdownflag:ready' && current.phase === 'loading') {
        current.phase = 'starting';
        event.source.postMessage({
          type: 'topdownflag:start', version: 1, runId: current.runId, mapId: 'outpost',
        }, event.origin);
        return;
      }
      if (data.runId !== current.runId) return;
      if (data.type === 'topdownflag:started' && current.phase === 'starting') {
        clearTimeout(current.timer);
        current.phase = 'playing';
        setState('playing');
        stage.current.scrollIntoView({ block: 'center', behavior: 'instant' });
        focusGame();
        return;
      }
      if (current.phase !== 'playing') return;
      if (data.type === 'topdownflag:left') {
        active.current = null;
        setState('idle');
      }
      if (data.type === 'topdownflag:finished' && validResult(data)) {
        active.current = null;
        const { blueScore, redScore, durationSeconds } = data;
        setRound({ account: current.account, matchId: current.matchId, score: { blueScore, redScore, durationSeconds } });
        setState('finished');
      }
    }
    window.addEventListener('message', receive);
    document.addEventListener('fullscreenchange', focusGame);
    return () => {
      clearTimeout(active.current?.timer);
      active.current = null;
      window.removeEventListener('message', receive);
      document.removeEventListener('fullscreenchange', focusGame);
    };
  }, []);

  async function start() {
    if (active.current) return;
    setRound(null);
    setFailure('');
    setState('checking');
    const attempt = {
      fail(message) {
        if (active.current !== attempt) return;
        clearTimeout(attempt.timer);
        active.current = null;
        setFailure(message);
        setState('error');
      },
    };
    active.current = attempt;
    try {
      const game = await api('/game', { signal: AbortSignal.timeout(15000) });
      if (!game.available) return attempt.fail('Bản Web của Outpost chưa sẵn sàng.');
      const account = await currentAccount();
      if (active.current !== attempt) return;
      if (account?.id !== user?.id) return attempt.fail('Tài khoản đã thay đổi. Hãy tải lại trang.');
      const runId = game.runId;
      const match = account && await api('/matches', {
        method: 'POST', body: { attemptId: runId, mapId: 'outpost', source: 'game' },
        signal: AbortSignal.timeout(15000),
      });
      if (active.current !== attempt) return;
      Object.assign(attempt, { runId, account, matchId: match?.id, phase: 'loading' });
      attempt.timer = setTimeout(() => attempt.fail('Game tải quá lâu. Hãy thử lại.'), 90000);
      setState('loading');
    } catch (error) {
      attempt.fail(errorMessage(error));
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
          {(state === 'playing' || state === 'loading') && <iframe ref={frame} src="/game/index.html?embed=1" title="TopdownFlag · Outpost" allow="fullscreen" />}
          {state === 'finished' && <EndScreen round={round} playAgain={start} />}
          {state !== 'playing' && state !== 'finished' && <div className="cover">
            {state === 'error' && <p role="alert">{failure}</p>}
            {state === 'checking' || state === 'loading'
              ? <p role="status">Đang tải Outpost…</p>
              : <button className="button" disabled={checking} onClick={start}>{state === 'error' ? 'Thử lại' : 'Chơi thử'} <span aria-hidden="true">▶</span></button>}
          </div>}
        </div>
        <div className="player-bar">
          <span>{fullscreenError ? 'Trình duyệt chưa mở được toàn màn hình.' : state === 'playing' ? 'WASD di chuyển · Tab xem bảng điểm' : 'Outpost · Đấu với bot'}</span>
          <div className="player-actions">
            <button className="outline" onClick={fullscreen}>⛶ Toàn màn hình</button>
          </div>
        </div>
      </section>
      <aside className="sidebar">
        <section><h2>Mục tiêu</h2><p>Mang cờ đội Đỏ về vòng nộp của đội Xanh. Đứng yên và giữ F trong 5 giây để ghi điểm.</p></section>
        <section><h2>Phím nhanh</h2><dl>{keys.map(([key, action]) => <div key={key}><dt><kbd>{key}</kbd></dt><dd>{action}</dd></div>)}</dl><a href="/#cach-choi">Xem hướng dẫn đầy đủ ↗</a></section>
        <section><h2>Lịch sử trận</h2><p>{user ? 'Tỉ số và thời lượng được lưu khi bạn hoàn thành trận.' : 'Bạn đang chơi với tư cách khách.'}</p>
          <a href={user ? '/profile' : loginLink()}>{user ? 'Xem hồ sơ →' : 'Đăng nhập để lưu kết quả →'}</a>
        </section>
      </aside>
    </div>
  </main>;
}
