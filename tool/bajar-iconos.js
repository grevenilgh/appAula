// Los emojis que usa la app, en un solo trazo (Noto Emoji, OFL), para los
// temas sobrios: busca los que hay en lib/ y baja de Google Fonts un fichero
// solo con esos. Volver a ejecutarlo si se pone un emoji nuevo en la app
// (test/tema_test.dart avisa): `node tool/bajar-iconos.js`.
const fs = require('fs');
const path = require('path');
const raiz = path.join(__dirname, '..');

const ficheros = (d) => fs.readdirSync(d, { withFileTypes: true }).flatMap((f) =>
  f.isDirectory() ? ficheros(path.join(d, f.name)) : f.name.endsWith('.dart') ? [path.join(d, f.name)] : []);
const emojis = new Set();
for (const f of ficheros(path.join(raiz, 'lib'))) {
  for (const linea of fs.readFileSync(f, 'utf8').split('\n')) {
    if (/^\s*\/\//.test(linea)) continue;
    for (const c of linea) if (/\p{Extended_Pictographic}/u.test(c)) emojis.add(c);
  }
}
const lista = [...emojis].sort();
(async () => {
  const url = 'https://fonts.googleapis.com/css2?family=Noto+Emoji:wght@500&text=' + encodeURIComponent(lista.join('') + '\u200d\ufe0f');
  const css = await (await fetch(url, { headers: { 'User-Agent': 'Mozilla/4.0' } })).text(); // así da .ttf
  const ttf = await fetch(css.match(/url\((.*?)\)/)[1]);
  if (!ttf.ok) throw new Error('No se ha podido bajar: ' + ttf.status);
  const datos = Buffer.from(await ttf.arrayBuffer());
  const destino = path.join(raiz, 'assets', 'fonts');
  fs.writeFileSync(path.join(destino, 'NotoEmoji.ttf'), datos);
  fs.writeFileSync(path.join(destino, 'NotoEmoji.txt'), lista.join('') + '\n');
  const ofl = await fetch('https://raw.githubusercontent.com/google/fonts/main/ofl/notoemoji/OFL.txt');
  if (!ofl.ok) throw new Error('Sin licencia: ' + ofl.status);
  fs.writeFileSync(path.join(destino, 'OFL-notoemoji.txt'), await ofl.text());
  console.log(lista.length, 'emojis,', datos.length, 'bytes');
})();
