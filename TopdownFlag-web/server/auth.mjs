import { createHash, randomBytes, randomUUID, scrypt, timingSafeEqual } from 'node:crypto';
import { promisify } from 'node:util';
import { Router } from 'express';
import { rateLimit } from 'express-rate-limit';
import { db, transaction } from './database.mjs';
import { fail, sessionCookieOptions } from './http.mjs';

const cookieName = 'topdownflag_session';
const sessionLifetime = 7 * 24 * 60 * 60 * 1000;
const deriveKey = promisify(scrypt);
const scryptOptions = { N: 2 ** 15, r: 8, p: 3, maxmem: 48 * 1024 * 1024 };
const dummyHash = `${'00'.repeat(16)}:${'00'.repeat(64)}`;

const createUser = db.prepare(`
  INSERT INTO users (id, email, display_name, password_hash, created_at)
  VALUES (?, ?, ?, ?, ?)
  ON CONFLICT (email) DO NOTHING
  RETURNING id, email, display_name AS displayName
`);
const findUser = db.prepare(`
  SELECT id, email, display_name AS displayName, password_hash AS passwordHash FROM users WHERE email = ?
`);
const readSession = db.prepare(`
  SELECT users.id, users.email, users.display_name AS displayName
  FROM sessions JOIN users ON sessions.user_id = users.id
  WHERE sessions.token_hash = ? AND sessions.expires_at > ?
`);
const createSession = db.prepare('INSERT INTO sessions VALUES (?, ?, ?, ?)');
const deleteSession = db.prepare('DELETE FROM sessions WHERE token_hash = ?');
const deleteExpired = db.prepare('DELETE FROM sessions WHERE expires_at <= ?');

function normalizeEmail(value) {
  return typeof value === 'string' ? value.trim().toLowerCase() : '';
}

function passwordKey(password, salt) {
  return deriveKey(password, salt, 64, scryptOptions);
}

async function hashPassword(password) {
  const salt = randomBytes(16);
  const hash = await passwordKey(password, salt);
  return `${salt.toString('hex')}:${hash.toString('hex')}`;
}

async function matchesPassword(password, encoded) {
  const [salt, hash] = encoded.split(':').map(hex => Buffer.from(hex, 'hex'));
  return timingSafeEqual(hash, await passwordKey(password, salt));
}

function digest(token) {
  return createHash('sha256').update(token).digest('hex');
}

function sessionHash(request) {
  const cookie = /(?:^|;\s*)topdownflag_session=([\w-]{43})(?:;|$)/.exec(request.headers.cookie ?? '');
  return cookie ? digest(cookie[1]) : null;
}

function issueSession(userId, request) {
  const token = randomBytes(32).toString('base64url');
  const now = Date.now();
  const createdAt = new Date(now).toISOString();
  const expiresAt = new Date(now + sessionLifetime).toISOString();
  deleteExpired.run(createdAt);
  deleteSession.run(sessionHash(request));
  createSession.run(digest(token), userId, createdAt, expiresAt);
  return token;
}

function currentUser(request) {
  const hash = sessionHash(request);
  return hash ? readSession.get(hash, new Date().toISOString()) ?? null : null;
}

export function requireUser(request, response, next) {
  const user = currentUser(request);
  if (!user) return fail(response, 401, 'AUTH_REQUIRED', 'Vui lòng đăng nhập để tiếp tục.');
  request.user = user;
  next();
}

const limitCredentials = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 20,
  standardHeaders: 'draft-8',
  legacyHeaders: false,
  handler: (_request, response) => fail(response, 429, 'TOO_MANY_REQUESTS', 'Bạn đã thử quá nhiều lần. Hãy thử lại sau.'),
});

export const auth = Router();

auth.post('/register', limitCredentials, async (request, response) => {
  const { email: emailInput, displayName: nameInput, password } = request.body ?? {};
  const email = normalizeEmail(emailInput);
  const displayName = typeof nameInput === 'string' ? nameInput.trim() : '';
  if (email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/u.test(email)) {
    return fail(response, 400, 'INVALID_EMAIL', 'Vui lòng nhập địa chỉ email hợp lệ.');
  }
  if (displayName.length < 2 || displayName.length > 60) {
    return fail(response, 400, 'INVALID_DISPLAY_NAME', 'Tên hiển thị phải có từ 2 đến 60 ký tự.');
  }
  if (typeof password !== 'string' || password.length < 12 || password.length > 128) {
    return fail(response, 400, 'INVALID_PASSWORD', 'Mật khẩu phải có từ 12 đến 128 ký tự.');
  }

  const passwordHash = await hashPassword(password);
  const registration = transaction(() => {
    const user = createUser.get(randomUUID(), email, displayName, passwordHash, new Date().toISOString());
    return user && { user, token: issueSession(user.id, request) };
  });
  if (!registration) return fail(response, 409, 'EMAIL_TAKEN', 'Email này đã được đăng ký.');
  response.cookie(cookieName, registration.token, { ...sessionCookieOptions(request), maxAge: sessionLifetime });
  response.status(201).json(registration.user);
});

auth.post('/login', limitCredentials, async (request, response) => {
  const { email: emailInput, password } = request.body ?? {};
  const email = normalizeEmail(emailInput);
  if (!email || email.length > 254 || typeof password !== 'string' || !password || password.length > 128) {
    return fail(response, 401, 'INVALID_LOGIN', 'Email hoặc mật khẩu chưa đúng.');
  }

  const user = findUser.get(email);
  const valid = await matchesPassword(password, user?.passwordHash ?? dummyHash);
  if (!user || !valid) return fail(response, 401, 'INVALID_LOGIN', 'Email hoặc mật khẩu chưa đúng.');
  const { id, displayName } = user;
  const token = transaction(() => issueSession(id, request));
  response.cookie(cookieName, token, { ...sessionCookieOptions(request), maxAge: sessionLifetime });
  response.json({ id, email, displayName });
});

auth.post('/logout', (request, response) => {
  deleteSession.run(sessionHash(request));
  response.clearCookie(cookieName, sessionCookieOptions(request)).sendStatus(204);
});

auth.get('/session', (request, response) => response.json(currentUser(request)));
auth.get('/me', requireUser, (request, response) => response.json(request.user));
