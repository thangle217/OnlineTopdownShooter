import { readFile, writeFile } from 'node:fs/promises';

const htmlPath = new URL('../public/game/index.html', import.meta.url);
const original = await readFile(htmlPath, 'utf8');
const readyHook = "window.parent.postMessage({ type: 'topdownflag:ready' }, window.location.origin);";
const errorHook = "window.parent.postMessage({ type: 'topdownflag:error' }, window.location.origin);";

if (!original.includes(readyHook)) {
  const readyMarker = "setStatusMode('hidden');";
  const errorMarker = 'function displayFailureNotice(err) {';
  if (!original.includes(readyMarker) || !original.includes(errorMarker)) {
    throw new Error('Không tìm thấy các điểm tích hợp trong HTML Web Demo của Godot.');
  }
  let html = original.replace(readyMarker, `${readyMarker}\n\t\t\t${readyHook}`);
  html = html.replace(errorMarker, `${errorMarker}\n\t\t${errorHook}`);
  await writeFile(htmlPath, html, 'utf8');
}

console.log('Godot Web Demo đã sẵn sàng cho trang /play.');
