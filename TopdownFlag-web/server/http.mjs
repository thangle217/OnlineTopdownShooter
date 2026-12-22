export function fail(response, status, code, message) {
  return response.status(status).json({ error: { code, message } });
}

const configuredOrigin = process.env.TOPDOWNFLAG_ORIGIN
  ? new URL(process.env.TOPDOWNFLAG_ORIGIN)
  : null;

export function sameOriginWrites(request, response, next) {
  if (['GET', 'HEAD', 'OPTIONS'].includes(request.method)) return next();
  const origin = request.get('origin');
  const expectedOrigin = configuredOrigin?.origin ?? `${request.protocol}://${request.get('host')}`;
  if (request.get('sec-fetch-site') === 'cross-site' || (origin && origin !== expectedOrigin)) {
    return fail(response, 403, 'ORIGIN_MISMATCH', 'Yêu cầu phải được gửi từ trang TopdownFlag.');
  }
  next();
}

export function sessionCookieOptions(request) {
  return {
    httpOnly: true,
    sameSite: 'lax',
    secure: request.secure || configuredOrigin?.protocol === 'https:' || process.env.NODE_ENV === 'production',
    path: '/',
  };
}
