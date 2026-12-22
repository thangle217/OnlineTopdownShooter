import { mkdirSync, readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { fileURLToPath } from 'node:url';

const databasePath = process.env.TOPDOWNFLAG_DB
  ? resolve(process.env.TOPDOWNFLAG_DB)
  : fileURLToPath(new URL('../data/topdownflag.sqlite', import.meta.url));
mkdirSync(dirname(databasePath), { recursive: true });

export const db = new DatabaseSync(databasePath);
db.exec('PRAGMA busy_timeout = 5000; PRAGMA foreign_keys = ON; PRAGMA journal_mode = WAL;');

export function transaction(operation) {
  db.exec('BEGIN IMMEDIATE');
  try {
    const result = operation();
    db.exec('COMMIT');
    return result;
  } catch (error) {
    db.exec('ROLLBACK');
    throw error;
  }
}

transaction(() => {
  const { user_version: version } = db.prepare('PRAGMA user_version').get();
  if (version > 1) throw new Error('Database was created by a newer version of TopdownFlag.');
  if (version === 0) {
    db.exec(readFileSync(new URL('./migrations/001-initial.sql', import.meta.url), 'utf8'));
    db.exec('PRAGMA user_version = 1');
  }
});
