import { useRef, useState } from 'react';
import { api, errorMessage, useApi } from './api.js';
import { loginLink } from './Account.jsx';

const outcomeLabels = { win: 'Thắng', loss: 'Thua', draw: 'Hòa' };
const dateTime = new Intl.DateTimeFormat('vi-VN', { dateStyle: 'short', timeStyle: 'short' });
const sample = { blueScore: 2, redScore: 1, durationSeconds: 184 };

function duration(seconds) {
  return `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, '0')}`;
}

function Scoreboard({ match }) {
  return <div className="match-score" aria-label="Tỉ số hai đội">
    <div><span>Đội Xanh</span><strong>{match.blueScore}</strong></div>
    <span aria-hidden="true">–</span>
    <div><span>Đội Đỏ</span><strong>{match.redScore}</strong></div>
  </div>;
}

function RequestError({ request }) {
  return <div className="inline-status">
    <p role="alert">{errorMessage(request.error)}</p>
    {request.error.status === 401
      ? <a className="outline" href={loginLink()}>Đăng nhập lại</a>
      : <button className="outline" onClick={request.retry}>Thử lại</button>}
  </div>;
}

export function Profile({ user }) {
  const pageInput = Number(new URLSearchParams(window.location.search).get('page'));
  const page = Number.isSafeInteger(pageInput) && pageInput > 0 && pageInput <= Math.floor(Number.MAX_SAFE_INTEGER / 10) ? pageInput : 1;
  const history = useApi(`/matches?page=${page}&limit=10`);
  const summary = useApi('/profile/summary');
  const [loggingOut, setLoggingOut] = useState(false);
  const [logoutError, setLogoutError] = useState(null);

  async function logout() {
    setLoggingOut(true);
    setLogoutError(null);
    try {
      await api('/auth/logout', { method: 'POST' });
      window.location.assign('/');
    } catch (error) {
      setLogoutError(error);
      setLoggingOut(false);
    }
  }

  const historyData = history.data;
  const pages = Math.max(1, Math.ceil((historyData?.total ?? 0) / 10));

  return <main className="wrap account-page" id="noi-dung">
    <div className="page-heading">
      <div><h1>Hồ sơ</h1><p className="page-note">{user.displayName}</p></div>
      <div className="page-actions">
        <a className="button" href="/play?mode=sample">Chạy trận mẫu</a>
        <button className="outline" disabled={loggingOut} onClick={logout}>{loggingOut ? 'Đang đăng xuất…' : 'Đăng xuất'}</button>
      </div>
    </div>
    {logoutError && <p className="form-error" role="alert">{errorMessage(logoutError)}</p>}
    {summary.loading && <p role="status">Đang tải thống kê…</p>}
    {summary.error && <RequestError request={summary} />}
    {summary.data && <dl className="profile-totals">
      {[['Tổng trận', 'totalMatches'], ['Thắng', 'wins'], ['Thua', 'losses'], ['Hòa', 'draws']].map(([label, key]) =>
        <div key={key}><dt>{label}</dt><dd>{summary.data[key]}</dd></div>)}
    </dl>}
    <section className="history" aria-labelledby="history-heading">
      <h2 id="history-heading">Lịch sử trận</h2>
      {history.loading && <p role="status">Đang tải lịch sử…</p>}
      {history.error && <RequestError request={history} />}
      {historyData?.total === 0 && <p className="page-note">Bạn chưa có trận nào đã lưu. Chọn <strong>Chạy trận mẫu</strong> để thử luồng lưu kết quả.</p>}
      {historyData?.items.length > 0 && <ul className="history-list">
        {historyData.items.map(match => <li key={match.id}>
          <a href={`/matches/${match.id}`}>
            <span><strong>Outpost</strong>{match.source === 'sample' && <small className="sample-tag">Trận mẫu</small>}<time dateTime={match.finishedAt}>{dateTime.format(new Date(match.finishedAt))}</time></span>
            <span className="history-result"><span className={`outcome outcome--${match.outcome}`}>{outcomeLabels[match.outcome]}</span><strong>{match.blueScore} – {match.redScore}</strong><span aria-hidden="true">→</span></span>
          </a>
        </li>)}
      </ul>}
      {historyData?.total > 0 && page > pages && <p className="page-note">Trang này đã vượt quá số trang lịch sử.</p>}
      {historyData && (pages > 1 || page > pages) && <nav className="history-pagination" aria-label="Phân trang lịch sử">
        {page > 1 && <a className="outline" href={`/profile?page=${Math.min(page - 1, pages)}`}>← Trang trước</a>}
        <span>Trang {page} / {pages}</span>
        {page < pages && <a className="outline" href={`/profile?page=${page + 1}`}>Trang sau →</a>}
      </nav>}
    </section>
  </main>;
}

export function MatchDetail({ id }) {
  const request = useApi(`/matches/${encodeURIComponent(id)}`);
  const match = request.data;
  return <main className="wrap account-page" id="noi-dung">
    <a className="back" href="/profile">← Về hồ sơ</a>
    <div className="result-card">
      <h1>Kết quả trận</h1>
      {request.loading && <p role="status">Đang tải kết quả…</p>}
      {request.error?.status === 404 && <p role="alert">{request.error.message}</p>}
      {request.error && request.error.status !== 404 && <RequestError request={request} />}
      {match && <>
        <p className="match-meta">Outpost{match.source === 'sample' && <span className="sample-tag">Trận mẫu</span>}</p>
        <Scoreboard match={match} />
        <p className={`outcome outcome--${match.outcome}`}>{outcomeLabels[match.outcome]}</p>
        <p className="page-note">Thời lượng {duration(match.durationSeconds)} · <time dateTime={match.finishedAt}>{dateTime.format(new Date(match.finishedAt))}</time></p>
        <div className="page-actions">
          <a className="button" href={match.source === 'sample' ? '/play?mode=sample' : '/play'}>Chơi lại</a>
          <a className="outline" href="/profile">Xem lịch sử</a>
        </div>
      </>}
    </div>
  </main>;
}

function newAttemptId() {
  if (crypto.randomUUID) return crypto.randomUUID();
  const bytes = crypto.getRandomValues(new Uint8Array(16));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  const hex = Array.from(bytes, byte => byte.toString(16).padStart(2, '0')).join('');
  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20)}`;
}

export function SampleMatch() {
  const attempt = useRef(null);
  const [match, setMatch] = useState(null);
  const [status, setStatus] = useState(null);
  const [error, setError] = useState(null);

  async function start() {
    attempt.current ??= newAttemptId();
    setStatus('Đang tạo trận…');
    setError(null);
    try {
      setMatch(await api('/matches', {
        method: 'POST',
        body: { attemptId: attempt.current, mapId: 'outpost', source: 'sample' },
      }));
    } catch (failure) {
      setError(failure);
    } finally {
      setStatus(null);
    }
  }

  async function save() {
    setStatus('Đang lưu kết quả…');
    setError(null);
    try {
      const result = await api(`/matches/${match.id}/result`, { method: 'PUT', body: sample });
      window.location.assign(`/matches/${result.id}`);
    } catch (failure) {
      setError(failure);
    } finally {
      setStatus(null);
    }
  }

  return <main className="wrap account-page" id="noi-dung">
    <a className="back" href="/profile">← Về hồ sơ</a>
    <div className="result-card">
      <h1>Trận mẫu</h1>
      <p className="page-note">Dùng tỉ số có sẵn để thử lưu và mở lại kết quả tại Outpost.</p>
      {match && <><Scoreboard match={sample} /><p className="page-note">Thời lượng {duration(sample.durationSeconds)}</p></>}
      {error && <p className="form-error" role="alert">{errorMessage(error)}</p>}
      <button type="button" className="button" disabled={Boolean(status)} onClick={match ? save : start}>
        {status ?? (match ? (error ? 'Thử lưu lại' : 'Lưu kết quả mẫu') : (error ? 'Thử tạo lại' : 'Bắt đầu trận mẫu'))}
      </button>
    </div>
  </main>;
}
