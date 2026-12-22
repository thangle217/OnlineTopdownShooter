import express from 'express';
import { randomUUID } from 'node:crypto';
import { existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { auth } from './server/auth.mjs';
import { matchApi } from './server/matches.mjs';
import { fail, sameOriginWrites } from './server/http.mjs';

const app = express();
const game = fileURLToPath(new URL('./public/game/', import.meta.url));
const site = fileURLToPath(new URL('./dist/', import.meta.url));

app.get('/api/health', (_request, response) => response.json({ status: 'ok' }));
app.get('/api/game', (_request, response) => {
  const files = ['index.html', 'index.js', 'index.pck', 'index.wasm', 'outpost-bridge.js'];
  response.set('Cache-Control', 'no-store').json({
    available: files.every(name => existsSync(game + name)),
    runId: randomUUID(),
  });
});
app.use('/api', (_request, response, next) => {
  response.set('Cache-Control', 'no-store');
  next();
}, sameOriginWrites, express.json({ limit: '8kb' }));
app.use('/api/auth', auth);
app.use('/api', matchApi);
app.use('/api', (_request, response) => fail(response, 404, 'NOT_FOUND', 'Không tìm thấy API này.'));
app.use('/api', (error, _request, response, next) => {
  if (response.headersSent) return next(error);
  if (error.type === 'entity.parse.failed') {
    return fail(response, 400, 'INVALID_JSON', 'Dữ liệu gửi lên chưa đúng định dạng.');
  }
  if (error.status === 413) {
    return fail(response, 413, 'BODY_TOO_LARGE', 'Dữ liệu gửi lên quá lớn.');
  }
  console.error('TopdownFlag API error:', error.code ?? error.name);
  return fail(response, 500, 'SERVER_ERROR', 'Máy chủ chưa xử lý được yêu cầu. Hãy thử lại.');
});
app.use('/game', express.static(game, { maxAge: 0, immutable: false }));
app.use('/game', (_request, response) => response.sendStatus(404));
app.use(express.static(site));
app.get(['/play', '/login', '/register', '/profile', '/matches/:id'], (_request, response) => {
  response.sendFile(site + 'index.html');
});

const server = app.listen(process.env.PORT || 3001, process.env.HOST || '0.0.0.0', () => {
  console.log(`TopdownFlag API listening on port ${server.address().port}`);
});
