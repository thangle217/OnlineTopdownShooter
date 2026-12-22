import { useEffect, useState } from 'react';

export async function api(path, { method = 'GET', body, signal } = {}) {
  const response = await fetch(`/api${path}`, {
    method,
    signal,
    ...(body === undefined ? {} : { headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) }),
  });
  if (response.status === 204) return null;
  const data = await response.json();
  if (!response.ok) {
    const error = new Error(data.error?.message ?? 'Không thể hoàn tất yêu cầu. Hãy thử lại.');
    error.code = data.error?.code;
    error.status = response.status;
    throw error;
  }
  return data;
}

export function useApi(path) {
  const [revision, setRevision] = useState(0);
  const [state, setState] = useState({ loading: true });
  useEffect(() => {
    const request = new AbortController();
    setState({ loading: true });
    api(path, { signal: request.signal }).then(
      data => { if (!request.signal.aborted) setState({ data }); },
      error => { if (!request.signal.aborted) setState({ error }); },
    );
    return () => request.abort();
  }, [path, revision]);
  return { ...state, retry: () => setRevision(value => value + 1) };
}

export function errorMessage(error) {
  return error.status ? error.message : 'Không thể kết nối với máy chủ. Hãy thử lại.';
}
