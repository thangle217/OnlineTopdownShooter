// The canvas normally consumes function keys. Let the browser handle F11,
// including in a standalone export. Do not cancel its default action.
function passFullscreenKey(event) {
  if (event.code === 'F11' || event.key === 'F11') event.stopImmediatePropagation();
}
window.addEventListener('keydown', passFullscreenKey, true);
window.addEventListener('keyup', passFullscreenKey, true);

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
    if (!data.ticket && typeof data.playerName === 'string') window.OutpostPage.playerName = data.playerName;
    if (data.ticket) {
      window.OutpostPage.ticket=data.ticket;
      window.OutpostPage.endpoint=(location.protocol==='https:'?'wss://':'ws://')+location.host+'/arena/'+data.ticket;
    }
    startGame();
    send('started', { runId });
  });

  window.OutpostPage = {
    playerName:'',
    ticket:'',
    language:new URLSearchParams(location.search).get('lang')==='vi'?'vi':'en',
    setLanguage(language){ this.language=language; send('language',{language,runId}); },
    network(rttMs, maxFrameGapMs, correctionPx) {
      this.stats = { rttMs, maxFrameGapMs, correctionPx };
    },
    disconnected(){ if (!ended) send('disconnect',{runId}); },
    ready(callback) {
      startGame = callback;
      send('ready');
    },
    error() {
      ended = true;
      send('error');
    },
    finish(blueScore, redScore, durationSeconds, rows) {
      if (!runId || ended) return;
      ended = true;
      send('finished', {
        runId, ...(rows ? {roster:JSON.parse(rows)} : {}), blueScore: Number(blueScore), redScore: Number(redScore), durationSeconds: Number(durationSeconds),
      });
    },
    leave() {
      if (!runId || ended) return;
      ended = true;
      send('left', { runId });
    },
  };
}
