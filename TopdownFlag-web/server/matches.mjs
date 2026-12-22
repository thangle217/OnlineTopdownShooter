import { randomUUID } from 'node:crypto';
import { Router } from 'express';
import { requireUser } from './auth.mjs';
import { db } from './database.mjs';
import { fail } from './http.mjs';

const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const fields = `id, map_id AS mapId, source, status, started_at AS startedAt,
  finished_at AS finishedAt, blue_score AS blueScore, red_score AS redScore, duration_seconds AS durationSeconds`;

const createMatch = db.prepare(`
  INSERT INTO matches (id, user_id, attempt_id, map_id, source, status, started_at)
  VALUES (?, ?, ?, ?, ?, 'started', ?)
  ON CONFLICT (user_id, attempt_id) DO NOTHING
  RETURNING ${fields}
`);
const findAttempt = db.prepare(`SELECT ${fields} FROM matches WHERE user_id = ? AND attempt_id = ?`);
const findFinished = db.prepare(`SELECT ${fields} FROM matches WHERE user_id = ? AND id = ? AND status = 'finished'`);
const finishMatch = db.prepare(`
  UPDATE matches SET status = 'finished', finished_at = ?, blue_score = ?, red_score = ?, duration_seconds = ?
  WHERE user_id = ? AND id = ? AND status = 'started'
  RETURNING ${fields}
`);
const listMatches = db.prepare(`
  SELECT ${fields} FROM matches WHERE user_id = ? AND status = 'finished' AND source = 'game'
  ORDER BY finished_at DESC, id DESC LIMIT ? OFFSET ?
`);
const summarize = db.prepare(`
  SELECT COUNT(*) AS totalMatches,
    COUNT(CASE WHEN blue_score > red_score THEN 1 END) AS wins,
    COUNT(CASE WHEN blue_score < red_score THEN 1 END) AS losses,
    COUNT(CASE WHEN blue_score = red_score THEN 1 END) AS draws
  FROM matches WHERE user_id = ? AND status = 'finished' AND source = 'game'
`);

function result(match) {
  const { blueScore, redScore } = match;
  return { ...match, outcome: blueScore === redScore ? 'draw' : blueScore > redScore ? 'win' : 'loss' };
}

function positiveInt(value) {
  return typeof value === 'string' && /^[1-9]\d*$/.test(value) ? Number(value) : NaN;
}

function matchMissing(response) {
  return fail(response, 404, 'MATCH_NOT_FOUND', 'Không tìm thấy trận này trong lịch sử của bạn.');
}

export const matchApi = Router();

matchApi.post('/matches', requireUser, (request, response) => {
  const { attemptId, mapId, source = 'game' } = request.body ?? {};
  if (typeof attemptId !== 'string' || !uuid.test(attemptId) || mapId !== 'outpost' || !['sample', 'game'].includes(source)) {
    return fail(response, 400, 'INVALID_MATCH', 'Mã lượt, bản đồ hoặc nguồn kết quả không hợp lệ.');
  }
  const attempt = attemptId.toLowerCase();
  const created = createMatch.get(randomUUID(), request.user.id, attempt, mapId, source, new Date().toISOString());
  if (created) return response.status(201).json(created);
  const existing = findAttempt.get(request.user.id, attempt);
  if (existing.mapId !== mapId || existing.source !== source) {
    return fail(response, 409, 'ATTEMPT_CONFLICT', 'Mã lượt này đã được dùng với thiết lập khác.');
  }
  response.json(existing.status === 'finished' ? result(existing) : existing);
});

matchApi.put('/matches/:id/result', requireUser, (request, response) => {
  const { blueScore, redScore, durationSeconds } = request.body ?? {};
  if (!uuid.test(request.params.id)) return matchMissing(response);
  if (![blueScore, redScore, durationSeconds].every(value => Number.isSafeInteger(value) && value >= 0)
      || blueScore > 5 || redScore > 5 || durationSeconds > 600) {
    return fail(response, 400, 'INVALID_RESULT', 'Tỉ số và thời lượng phải là số nguyên không âm.');
  }
  const id = request.params.id.toLowerCase();
  const finished = finishMatch.get(new Date().toISOString(), blueScore, redScore, durationSeconds, request.user.id, id);
  if (finished) return response.json(result(finished));
  const existing = findFinished.get(request.user.id, id);
  if (!existing) return matchMissing(response);
  if (existing.blueScore !== blueScore || existing.redScore !== redScore || existing.durationSeconds !== durationSeconds) {
    return fail(response, 409, 'RESULT_CONFLICT', 'Trận này đã được lưu với kết quả khác.');
  }
  response.json(result(existing));
});

matchApi.get('/matches', requireUser, (request, response) => {
  const page = positiveInt(request.query.page ?? '1');
  const limit = positiveInt(request.query.limit ?? '10');
  const offset = (page - 1) * limit;
  if (!Number.isSafeInteger(offset) || !Number.isSafeInteger(page) || !Number.isSafeInteger(limit) || limit > 50) {
    return fail(response, 400, 'INVALID_PAGINATION', 'Số trang hoặc số kết quả mỗi trang không hợp lệ.');
  }
  const { totalMatches: total } = summarize.get(request.user.id);
  const items = listMatches.all(request.user.id, limit, offset).map(result);
  response.json({ items, page, limit, total });
});

matchApi.get('/matches/:id', requireUser, (request, response) => {
  if (!uuid.test(request.params.id)) return matchMissing(response);
  const row = findFinished.get(request.user.id, request.params.id.toLowerCase());
  if (!row) return matchMissing(response);
  response.json(result(row));
});

matchApi.get('/profile/summary', requireUser, (request, response) => {
  response.json(summarize.get(request.user.id));
});
