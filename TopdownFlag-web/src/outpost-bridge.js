// Copied into the Godot export by prepare:game. One iframe owns one attempt.
if (window.parent !== window && new URLSearchParams(location.search).get('embed') === '1') {
  const origin = location.origin;
  const send = (name, data = {}) => window.parent.postMessage({
    version: 1, type: 'topdownflag:' + name, ...data,
  }, origin);
  let startGame;
  let runId;
  let ended = false;

  window.addEventListener('message', event => {
    if (event.origin !== origin || event.source !== window.parent || !startGame || runId || ended) return;
    const data = event.data;
    if (data?.version !== 1 || data.type !== 'topdownflag:start' || data.mapId !== 'outpost'
        || typeof data.runId !== 'string' || !data.runId) return;
    runId = data.runId;
    startGame();
    send('started', { runId });
  });

  window.OutpostPage = {
    ready(callback) {
      startGame = callback;
      send('ready');
    },
    error() {
      ended = true;
      send('error');
    },
    finish(blueScore, redScore, durationSeconds) {
      if (!runId || ended) return;
      ended = true;
      send('finished', {
        runId, blueScore: Number(blueScore), redScore: Number(redScore), durationSeconds: Number(durationSeconds),
      });
    },
    leave() {
      if (!runId || ended) return;
      ended = true;
      send('left', { runId });
    },
  };
}
