// Captura de la app en el navegador con tamaño de móvil (412x915, x2):
//   node tool/captura.js "<query de la url>" salida.png [x,y]
// Con x,y (en puntos de la pantalla de 412x915) toca ahí antes de capturar.
// Necesita build/web servido (node tool/servir.js) y Chrome instalado.
const { spawn } = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');

const [query, salida, toque] = process.argv.slice(2);
const chrome = 'C:/Program Files/Google/Chrome/Application/chrome.exe';
const perfil = fs.mkdtempSync(path.join(os.tmpdir(), 'captura-'));
const puerto = 9333;
const proc = spawn(chrome, ['--headless=new', '--disable-gpu', `--remote-debugging-port=${puerto}`, `--user-data-dir=${perfil}`, 'about:blank']);
const espera = (ms) => new Promise((r) => setTimeout(r, ms));

(async () => {
  let pagina;
  for (let i = 0; i < 40 && !pagina; i++) {
    await espera(250);
    try {
      const l = await (await fetch(`http://127.0.0.1:${puerto}/json/list`)).json();
      pagina = l.find((p) => p.type === 'page');
    } catch {}
  }
  const ws = new WebSocket(pagina.webSocketDebuggerUrl);
  await new Promise((r) => (ws.onopen = r));
  let n = 0;
  const pend = new Map();
  ws.onmessage = (m) => {
    const d = JSON.parse(m.data);
    if (d.id && pend.has(d.id)) pend.get(d.id)(d.result);
  };
  const cmd = (method, params = {}) =>
    new Promise((r) => {
      const id = ++n;
      pend.set(id, r);
      ws.send(JSON.stringify({ id, method, params }));
    });
  await cmd('Emulation.setDeviceMetricsOverride', { width: 412, height: 915, deviceScaleFactor: 2, mobile: true });
  await cmd('Page.enable');
  await cmd('Page.navigate', { url: `http://localhost:8771/?hoy=2026-12-17&${query}` });
  await espera(7000);
  if (toque) {
    const [x, y] = toque.split(',').map(Number);
    for (const type of ['mousePressed', 'mouseReleased']) {
      await cmd('Input.dispatchMouseEvent', { type, x, y, button: 'left', clickCount: 1 });
    }
    await espera(1500);
  }
  const { data } = await cmd('Page.captureScreenshot', { format: 'png' });
  fs.writeFileSync(salida, Buffer.from(data, 'base64'));
  ws.close();
  proc.kill();
  process.exit(0);
})();
