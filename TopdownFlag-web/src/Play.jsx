import { accountName, matchName, version } from '../protocol.mjs';
import { tr } from './locale.js';
import { useEffect, useRef, useState } from 'react';
import { api, errorMessage } from './api.js';
import { loginLink } from './Account.jsx';
import outpost from './art/outpost-aerial.webp';
import { Roster } from './MatchHistory.jsx';
import { language, changeLanguage } from './locale.js';

function queue(op,token,name) {
  return api('/queue',{method:'POST',body:{op,token,build:version,name},signal:AbortSignal.timeout(8000)});
}

function NameEditor({ name, save, cancel }) {
  const [draft, setDraft] = useState(name);
  const valid = matchName(draft);
  const invalid = Boolean(draft.trim() && !valid);
  return <form className="name-editor" onSubmit={event=>{
    event.preventDefault();
    if (!invalid) save(valid);
  }} onKeyDown={event=>{ if (event.key==='Escape') cancel(); }}>
    <label htmlFor="match-name">{tr("Tên trong trận")}</label>
    <input id="match-name" autoFocus autoComplete="off" spellCheck={false}
      placeholder={tr("Nhập tên của bạn")} value={draft} aria-invalid={invalid}
      aria-describedby="name-help" onChange={event=>setDraft(event.target.value)} />
    <small id="name-help">{tr("2–16 ký tự gồm chữ, số, khoảng trắng hoặc . _ -")}</small>
    <div><button type="button" className="outline" onClick={cancel}>{tr("Hủy")}</button>
      <button className="button" disabled={invalid}>{valid ? tr("Lưu tên") : tr("Dùng tên mặc định")}</button></div>
  </form>;
}

const keys = () => [
  ['WASD', tr("Di chuyển")], [tr("Chuột"), tr("Ngắm và bắn")], ['1–5', tr("Đổi trang bị")],
  ['R', tr("Nạp đạn")], ['F', tr("Nhặt hoặc nộp cờ")], ['G', tr("Thả cờ")], ['E', tr("Nhận thưởng")],
  ['M', tr("Bản đồ")], ['Tab', tr("Bảng điểm")], ['Esc', tr("Cài đặt")], ['F11', tr("Toàn màn hình")],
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
  const [state, setState] = useState(round.online ? 'pvp' : account ? 'saving' : 'guest');
  const [message, setMessage] = useState('');
  const [revision, setRevision] = useState(0);

  useEffect(() => {
    if (!account || round.online) return;
    const controller = new AbortController();
    async function save() {
      try {
        const current = await currentAccount();
        if (controller.signal.aborted) return;
        if (current?.id !== account.id) {
          setState('login');
          setMessage(tr("Đăng nhập lại bằng tài khoản đã bắt đầu trận này."));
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
  }, [account, matchId, score, revision, round.online]);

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
      else setMessage(tr("Hãy dùng tài khoản ban đầu."));
    } catch (error) {
      setMessage(errorMessage(error));
    }
  }

  const { blueScore, redScore, durationSeconds } = score;
  return <div className="cover match-end">
    <strong>{blueScore === redScore ? tr("Hòa") : blueScore > redScore ? tr("Đội xanh thắng") : tr("Đội đỏ thắng")}</strong>
    <div className="round-score"><b>{blueScore}</b> – <b>{redScore}</b></div>
    <span>{tr("Outpost ·")} {Math.floor(durationSeconds / 60)}:{String(durationSeconds % 60).padStart(2, '0')}</span>
    <Roster rows={score.roster} />
    {state === 'pvp' && <><button className="button" onClick={playAgain}>{tr("Chơi lại")}</button>{account && <a href="/profile">{tr("Xem lịch sử")}</a>}</>}
    {state === 'saving' && <p role="status">{tr("Đang lưu kết quả…")}</p>}
    {message && <p role="alert">{tr(message)}</p>}
    {state === 'guest' && <>
      <button className="button" onClick={playAgain}>{tr("Chơi lại")}</button>
      <a href={loginLink()}>{tr("Đăng nhập để lưu các trận sau →")}</a>
    </>}
    {state === 'login' && <form className="rejoin" onSubmit={login}>
      <input type="email" value={account.email} aria-label="Email" autoComplete="username" readOnly />
      <input type="password" name="password" aria-label={tr("Mật khẩu")} placeholder={tr("Mật khẩu")} required autoComplete="current-password" />
      <button className="button">{tr("Đăng nhập và lưu")}</button>
    </form>}
    {state === 'failed' && <button className="button" onClick={retry}>{tr("Thử lưu lại")}</button>}
  </div>;
}

// F11 belongs to the top-level browser. Element fullscreen consumes Escape
// before the embedded game can use it for the pause menu.
function browserFullscreen() {
  return window.matchMedia('(display-mode: fullscreen)').matches ||
    (screen.height > 0 && Math.abs(innerHeight - screen.height) <= 1 &&
      Math.abs(innerWidth - screen.width) <= 1);
}

function focusCanvas(frame) {
  frame?.contentDocument?.getElementById('canvas')?.focus({ preventScroll: true });
}

export default function Play({ user, checking }) {
  const nameKey = 'outpost-name:' + (user?.id ?? 'guest');
  const [alias, setAlias] = useState(() => matchName(localStorage.getItem(nameKey)));
  const playerName = alias || accountName(user?.displayName);
  const [editing, setEditing] = useState(false);
  function saveName(name) {
    if (name) localStorage.setItem(nameKey,name);
    else localStorage.removeItem(nameKey);
    setAlias(name);
    setEditing(false);
  }
  const [state, setState] = useState('idle');
  const [failure, setFailure] = useState('');
  const [expanded, setExpanded] = useState(false);
  const [browserFull, setBrowserFull] = useState(browserFullscreen);
  const [ping,setPing] = useState(null);
  useEffect(()=>{
    if(state!=='playing') return;
    const timer=setInterval(()=>{
      const value=frame.current?.contentWindow?.OutpostPage?.stats?.rttMs;
      setPing(Number.isFinite(value) ? value : null);
    },1000);
    return ()=>clearInterval(timer);
  },[state]);
  const fillScreen = browserFull && (state === 'loading' || state === 'playing');
  const [round, setRound] = useState(null);
  const stage = useRef(null);
  const frame = useRef(null);
  const active = useRef(null);

  const lang = language();
  useEffect(()=>{
    const bridge = frame.current?.contentWindow?.OutpostPage;
    if (bridge && bridge.language !== lang) {
      bridge.language=lang;
      bridge.onLanguage?.(lang);
    }
  },[lang,state]);
  const [pending, setPending] = useState(null);
  const [resume, setResume] = useState(() => sessionStorage.getItem('outpost-seat'));
  const job = useRef(0);

  function clearSeat() {
    sessionStorage.removeItem('outpost-seat');
    setResume(null);
  }

  async function cancel(toBots = false) {
    job.current++;
    const token = sessionStorage.getItem('outpost-seat');
    if (token) {
      try { await queue('leave',token); }
      catch(error) {
        if (error.status !== 410) { setFailure(errorMessage(error)); setState('error'); return; }
      }
    }
    clearSeat();
    setPending(null);
    setState('idle');
    if (toBots) start();
  }

  async function quick(token) {
    const id = ++job.current;
    setFailure('');
    setPending(null);
    setState('finding');
    setRound(null);
    try {
      const game = await api('/game');
      if (!game.available) throw Object.assign(new Error(tr("Bản Web của Outpost chưa sẵn sàng.")),{status:503});
      if (id !== job.current) return;
      let result = token ? await queue('poll',token) : await queue('join',undefined,playerName || undefined);
      while (id === job.current) {
        sessionStorage.setItem('outpost-seat',result.token);
        setResume(result.token);
        setPending(result);
        if (result.state === 'alone') { setState('alone'); return; }
        if (result.state === 'finished') { clearSeat(); setState('idle'); return; }
        if (result.state === 'ready') {
          await start(result);
          return;
        }
        if (result.state === 'active') {
          setState('busy');
          return;
        }
        await new Promise(resolve=>setTimeout(resolve,600));
        if (id !== job.current) return;
        result = await queue('poll',result.token);
      }
      if (!token && result.token) await queue('leave',result.token);
    } catch(error) {
      if (id !== job.current) return;
      if (error.status === 410) clearSeat();
      setFailure(errorMessage(error));
      setState('error');
    }
  }


  useEffect(() => {
    const displayMode = window.matchMedia('(display-mode: fullscreen)');
    function syncFullscreen() {
      const full = browserFullscreen();
      setBrowserFull(full);
      if (full) setExpanded(false);
    }
    function receive(event) {
      if (event.origin !== window.location.origin || !frame.current || event.source !== frame.current.contentWindow) return;
      const current = active.current;
      const data = event.data;
      if (!current || data?.version !== 1) return;
      if (data.type === 'topdownflag:language') { changeLanguage(data.language); return; }
      if (data.type === 'topdownflag:disconnect' && current.online) {
        current.fail(tr("Đã mất kết nối. Bạn có 60 giây để trở lại."));
        queue('poll',current.online.token).then(data=>{
          if(data.state==='alone' && !active.current) setState('alone');
        }).catch(()=>{});
        return;
      }
      if (data.type === 'topdownflag:error') {
        current.fail(tr("Không tải được game. Hãy kiểm tra trình duyệt và thử lại."));
        return;
      }
      if (data.type === 'topdownflag:ready' && current.phase === 'loading') {
        current.phase = 'starting';
        event.source.postMessage({
          type: 'topdownflag:start', version: 1, runId: current.runId, mapId: 'outpost', ticket:current.online?.ticket,
          playerName: current.playerName,
        }, event.origin);
        return;
      }
      if (data.runId !== current.runId) return;
      if (data.type === 'topdownflag:started' && current.phase === 'starting') {
        clearTimeout(current.timer);
        current.phase = 'playing';
        setState('playing');
        stage.current.scrollIntoView({ block: 'center', behavior: 'instant' });
        focusCanvas(frame.current);
        return;
      }
      if (current.phase !== 'playing') return;
      if (data.type === 'topdownflag:left') {
        active.current = null;
        if(current.online) {queue('leave',current.online.token).catch(()=>{});clearSeat();}
        setState('idle');
      }
      if (data.type === 'topdownflag:finished' && validResult(data)) {
        active.current = null;
        const { blueScore, redScore, durationSeconds } = data;
        if(current.online) clearSeat();
        setRound({ online:Boolean(current.online),account: current.account, matchId: current.matchId, score: { blueScore, redScore, durationSeconds, roster:data.roster } });
        setState('finished');
      }
    }
    window.addEventListener('message', receive);
    window.addEventListener('resize', syncFullscreen);
    displayMode.addEventListener('change', syncFullscreen);
    return () => {
      clearTimeout(active.current?.timer);
      active.current = null;
      window.removeEventListener('message', receive);
      window.removeEventListener('resize', syncFullscreen);
      displayMode.removeEventListener('change', syncFullscreen);
    };
  }, []);

  async function start(online = null) {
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
      if (!game.available) return attempt.fail(tr("Bản Web của Outpost chưa sẵn sàng."));
      const account = await currentAccount();
      if (active.current !== attempt) return;
      if (account?.id !== user?.id) return attempt.fail(tr("Tài khoản đã thay đổi. Hãy tải lại trang."));
      const runId = game.runId;
      const match = account && !online && await api('/matches', {
        method: 'POST', body: { attemptId: runId, mapId: 'outpost', source: 'game' },
        signal: AbortSignal.timeout(15000),
      });
      if (active.current !== attempt) return;
      Object.assign(attempt, { prefix: game.prefix || "/game", online, playerName, lang:language(),runId, account, matchId: match?.id, phase: 'loading' });
      attempt.timer = setTimeout(() => attempt.fail(tr("Game tải quá lâu. Hãy thử lại.")), 100000);
      setState('loading');
    } catch (error) {
      attempt.fail(errorMessage(error));
    }
  }

  function toggleExpanded() {
    setExpanded(value => !value);
    if (state === 'playing') focusCanvas(frame.current);
  }

  return <main id="noi-dung" className="wrap play-page">
    <a className="back" href="/">{tr("← Giới thiệu game")}</a>
    <div className="play-title"><div><p className="eyebrow"><span /> {tr("Cướp cờ · 5v5")}</p><h1>Outpost</h1></div><p className="device">{tr("Bàn phím + chuột")}</p></div>
    <div className="play-grid">
      <section className="player" data-size={fillScreen ? "fullscreen" : expanded ? "expanded" : "inline"} ref={stage} aria-label={tr("Khung chơi TopdownFlag")}>
        <div className="screen" style={{ '--outpost': `url(${outpost})` }}>
          {(state === 'playing' || state === 'loading') && <iframe ref={frame} src={active.current.prefix+"/index.html?embed=1&lang="+active.current.lang} title={tr("TopdownFlag · Outpost")} />}
          {state === 'finished' && <EndScreen round={round} playAgain={()=>round.online?quick():start()} />}
          {state !== 'playing' && state !== 'finished' && <div className="cover">
            {state === 'error' && <p role="alert">{tr(failure)}</p>}
            {state === 'checking' || state === 'loading'
              ? <p role="status">{tr("Đang tải Outpost…")}</p>
              : editing ? <NameEditor name={playerName} save={saveName} cancel={()=>setEditing(false)} />
              : <div className="choices">
                {!checking && !resume && state!=='finding' && <div className="identity">
                  <button type="button" className="name-button" onClick={()=>setEditing(true)}>
                    <svg viewBox="0 0 20 20" width="16" height="16" fill="none" stroke="currentColor" strokeWidth="1.7" aria-hidden="true">
                      <path d="M3 17l1-4L14.5 2.5l3 3L7 16zM12 5l3 3" />
                    </svg>
                    {playerName && <b>{playerName}</b>}
                    <span>{playerName ? tr("Đổi tên") : tr("Đặt tên")}</span>
                  </button>
                </div>}
                {state==='finding' && <p role="status">{pending?.state==='starting' ? tr("Đang mở phòng…") :
                  <>{tr("Đang tìm trận…")} {pending?.left ?? 25}s</>}</p>}
                {state==='busy' && <p>{tr("Phiên chơi vẫn đang kết nối.")}</p>}
                {state==='alone' && <p>{tr("Chưa tìm thấy đối thủ.")}</p>}
                {state==='alone' && <button className="button" onClick={async()=>{await cancel();quick();}}>{tr("Tìm tiếp")}</button>}
                {!['finding','alone'].includes(state) && <button className="button" disabled={checking} onClick={()=>quick(resume)}>
                  {resume ? tr("Kết nối lại") : tr("Chơi nhanh")} <span aria-hidden="true">▶</span>
                </button>}
                {state!=='finding' && <button className="outline" disabled={checking} onClick={()=>cancel(true)}>{tr("Chơi với máy")}</button>}
                {(resume || state==='finding') && <button className="outline" onClick={()=>cancel()}>{tr("Hủy")}</button>}
              </div>}
          </div>}
        </div>
        <div className="player-bar">
          <span>{state === "playing" ? tr("Esc mở menu · F11 bật/tắt toàn màn hình") : tr("Outpost · 5v5")}</span>
          <div className="player-actions">
            {state==='playing' && ping!==null && <span>RTT {ping} ms</span>}
            <button className="outline" aria-pressed={expanded} onClick={toggleExpanded}>{expanded ? tr("Thu nhỏ") : tr("Mở rộng")}</button>
          </div>
        </div>
      </section>
      <aside className="sidebar">
        <section><h2>{tr("Mục tiêu")}</h2><p>{tr("Mang cờ địch về vòng nộp của đội bạn. Đứng yên và giữ F trong 5 giây để ghi điểm.")}</p></section>
        <section><h2>{tr("Phím nhanh")}</h2><dl>{keys().map(([key, action]) => <div key={key}><dt><kbd>{key}</kbd></dt><dd>{action}</dd></div>)}</dl><a href="/#cach-choi">{tr("Xem hướng dẫn đầy đủ ↗")}</a></section>
        <section><h2>{tr("Lịch sử trận")}</h2><p>{user ? tr("Tỉ số và thời lượng được lưu khi bạn hoàn thành trận.") : tr("Bạn đang chơi với tư cách khách.")}</p>
          <a href={user ? '/profile' : loginLink()}>{user ? tr("Xem hồ sơ →") : tr("Đăng nhập để lưu kết quả →")}</a>
        </section>
      </aside>
    </div>
  </main>;
}
