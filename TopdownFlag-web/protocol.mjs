// Shared by the browser bundle, coordinator and local probes. Bump for incompatible RPC changes.
export const version = 'outpost-2';

// A match name is cosmetic. Only the account/session token identifies the seat.
export function matchName(value) {
  if (typeof value !== 'string') return '';
  const name = value.normalize('NFC').trim().replace(/ +/g, ' ');
  return /^[\p{L}\p{N} ._-]{2,16}$/u.test(name) && /[\p{L}\p{N}]/u.test(name) ? name : '';
}

export function accountName(value) {
  return matchName(Array.from(value?.normalize('NFC') ?? '').slice(0,16).join(''));
}
