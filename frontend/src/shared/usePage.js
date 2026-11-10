import { useCallback, useEffect, useRef, useState } from 'react';

const REFRESH_INTERVAL_MS = 5 * 60 * 1000;

async function requestJson(path, fields) {
  const headers = { Accept: 'application/json' };
  let response;

  try {
    const options = { headers };
    if (fields) {
      options.method = 'POST';
      options.headers = {
        ...headers,
        'Content-Type': 'application/json',
        'X-CSRF-Token': document.querySelector('meta[name=csrf-token]').content,
      };
      options.body = JSON.stringify(fields);
    }
    response = await fetch('/api' + path, options);
  } catch {
    throw new Error(
      'Could not reach Appointment Flow. Check that the app is running, then refresh.',
    );
  }

  const payload = await response.json().catch(() => null);
  if (!response.ok) {
    throw new Error(
      payload?.error ||
        `Appointment Flow could not complete this request (HTTP ${response.status}). Refresh to try again.`,
    );
  }
  if (!payload || typeof payload !== 'object') {
    throw new Error(
      'Appointment Flow returned an invalid response. Refresh to try again.',
    );
  }
  return payload;
}

export function usePage(url, { autoRefresh = false } = {}) {
  const [data, setData] = useState(null);
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');
  const [busy, setBusy] = useState(false);
  const [loading, setLoading] = useState(true);
  const latestRequest = useRef(0);

  const refresh = useCallback(async () => {
    const requestId = ++latestRequest.current;
    setError('');
    setLoading(true);

    try {
      const result = await requestJson(url);
      if (requestId === latestRequest.current) setData(result);
    } catch (error) {
      if (requestId === latestRequest.current) setError(error.message);
    } finally {
      if (requestId === latestRequest.current) setLoading(false);
    }
  }, [url]);

  useEffect(() => {
    setNotice('');
    refresh();
    return () => {
      latestRequest.current += 1;
    };
  }, [refresh]);

  useEffect(() => {
    if (!autoRefresh || busy) return;

    const timer = window.setInterval(() => {
      if (!document.hidden) refresh();
    }, REFRESH_INTERVAL_MS);
    return () => window.clearInterval(timer);
  }, [autoRefresh, busy, refresh]);

  async function submit(target, fields, afterSuccess) {
    const pageRequestId = latestRequest.current;
    setBusy(true);
    setError('');
    setNotice('');

    try {
      const result = await requestJson(target, fields);
      if (pageRequestId !== latestRequest.current) return;

      if (result.path) {
        window.location.assign(result.path);
        return;
      }

      setNotice(result.message);
      afterSuccess?.();
      await refresh();
    } catch (error) {
      if (pageRequestId === latestRequest.current) setError(error.message);
    } finally {
      setBusy(false);
    }
  }

  return { data, error, notice, busy, loading, submit };
}
