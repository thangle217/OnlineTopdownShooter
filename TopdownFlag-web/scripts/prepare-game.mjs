import { copyFile, readFile, writeFile } from 'node:fs/promises';

const destination = new URL('../public/game/', import.meta.url);
const htmlPath = new URL('index.html', destination);
const html = (await readFile(htmlPath, 'utf8'))
  .replace("window.parent.postMessage({ type: 'topdownflag:ready' }, window.location.origin);", '')
  .replace("window.parent.postMessage({ type: 'topdownflag:error' }, window.location.origin);", '');
const tag = '<script src="outpost-bridge.js"></script>';
const marker = 'function displayFailureNotice(err) {';
if (!html.includes('</head>') || !html.includes(marker)) {
  throw new Error('Cần xuất lại Web Demo bằng đúng mẫu HTML Godot.');
}
await copyFile(new URL('../src/outpost-bridge.js', import.meta.url), new URL('outpost-bridge.js', destination));
if (!html.includes(tag)) {
  await writeFile(htmlPath, html.replace('</head>', tag + '\n</head>')
    .replace(marker, marker + '\n\t\twindow.OutpostPage?.error();'), 'utf8');
}
console.log('Godot Web Demo đã sẵn sàng cho trang /play.');
