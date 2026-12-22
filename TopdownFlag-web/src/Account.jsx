import { useState } from 'react';
import { api, errorMessage } from './api.js';
import './account.css';

const formFields = {
  INVALID_EMAIL: 'email',
  EMAIL_TAKEN: 'email',
  INVALID_DISPLAY_NAME: 'displayName',
  INVALID_PASSWORD: 'password',
};

export function loginLink(path = window.location.pathname + window.location.search) {
  return `/login?${new URLSearchParams({ next: path })}`;
}

function afterAuthentication() {
  const next = new URLSearchParams(window.location.search).get('next');
  if (next === '/play' || next === '/play?mode=sample' || next === '/profile') return next;
  if (next && /^\/matches\/[0-9a-f-]{36}$/i.test(next)) return next;
  return '/profile';
}

export function PrivatePage({ session, children }) {
  if (session.data) return children;
  return <main className="wrap account-page" id="noi-dung">
    {session.loading ? <p role="status">Đang kiểm tra đăng nhập…</p> : (!session.error || session.error.status === 401) ? <>
      <h1>Đăng nhập</h1>
      <p className="page-note">Đăng nhập để xem và lưu lịch sử trận của bạn.</p>
      <a className="button" href={loginLink()}>Đăng nhập</a>
    </> : <>
      <p role="alert">{errorMessage(session.error)}</p>
      <button type="button" className="outline" onClick={session.retry}>Thử lại</button>
    </>}
  </main>;
}

export function Account({ registration, user }) {
  const [pending, setPending] = useState(false);
  const [error, setError] = useState(null);
  const destination = afterAuthentication();
  const accept = registration ? 'Tạo tài khoản' : 'Đăng nhập';
  const otherPage = registration ? '/login' : '/register';
  const field = formFields[error?.code];

  async function submit(event) {
    event.preventDefault();
    const values = new FormData(event.currentTarget);
    const body = { email: values.get('email'), password: values.get('password') };
    if (registration) body.displayName = values.get('displayName');
    setPending(true);
    setError(null);
    try {
      await api(`/auth${registration ? '/register' : '/login'}`, { method: 'POST', body });
      window.location.assign(destination);
    } catch (failure) {
      setError(failure);
    } finally {
      setPending(false);
    }
  }

  return <main className="wrap account-page" id="noi-dung">
    <div className="account-card">
      <h1>{registration ? 'Đăng ký' : 'Đăng nhập'}</h1>
      {user ? <>
        <p className="page-note">Bạn đang đăng nhập với tên {user.displayName}.</p>
        <a href={destination} className="button">Tiếp tục</a>
      </> : <>
        <form className="account-form" onSubmit={submit}>
          {registration && <label htmlFor="displayName">
            Tên hiển thị
            <input name="displayName" id="displayName" autoComplete="nickname" required minLength={2} maxLength={60}
              aria-invalid={field === 'displayName'} aria-describedby={field === 'displayName' ? 'account-error' : undefined} />
            {field === 'displayName' && <span id="account-error" className="form-error" role="alert">{errorMessage(error)}</span>}
          </label>}
          <label htmlFor="email">
            Email
            <input name="email" id="email" autoComplete="username" type="email" required maxLength={254}
              aria-invalid={field === 'email'} aria-describedby={field === 'email' ? 'account-error' : undefined} />
            {field === 'email' && <span id="account-error" className="form-error" role="alert">{errorMessage(error)}</span>}
          </label>
          <label htmlFor="password">
            Mật khẩu
            <input name="password" id="password" type="password" autoComplete={registration ? 'new-password' : 'current-password'}
              required minLength={registration ? 12 : undefined} maxLength={128}
              aria-invalid={field === 'password'}
              aria-describedby={field === 'password' ? 'account-error' : registration ? 'password-tip' : undefined} />
            {field === 'password'
              ? <span id="account-error" className="form-error" role="alert">{errorMessage(error)}</span>
              : registration && <span id="password-tip" className="field-tip">Tối thiểu 12 ký tự.</span>}
          </label>
          {error && !field && <p className="form-error" role="alert">{errorMessage(error)}</p>}
          <button type="submit" className="button" disabled={pending}>{pending ? 'Đang xử lý…' : accept}</button>
        </form>
        <p className="account-switch">
          {registration ? 'Đã có tài khoản?' : 'Chưa có tài khoản?'}{' '}
          <a href={`${otherPage}?${new URLSearchParams({ next: destination })}`}>{registration ? 'Đăng nhập' : 'Đăng ký'}</a>
        </p>
        <a className="back" href="/play">Chơi thử với tư cách khách →</a>
      </>}
    </div>
  </main>;
}
