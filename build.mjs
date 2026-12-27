// Packs every plugin of this folder for download and writes the catalog that
// QOQORO's Plugins dialog reads: per plugin its .zip, its size and its SHA-256.
//   node build.mjs --out <folder> --zips <address the .zip files are at> [--repo <repository> --dir <folder in it>]
// Writes <folder>/catalog.json and <folder>/zips/<id>-<version>.zip. The same
// input always gives the same bytes (fixed times, sorted names).
import {readFileSync, writeFileSync, mkdirSync, rmSync, readdirSync, statSync, existsSync} from 'node:fs';
import {createHash} from 'node:crypto';
import {crc32, deflateRawSync} from 'node:zlib';
import {join, dirname, extname} from 'node:path';
import {fileURLToPath} from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const option = (name, fallback = '') => { const i = process.argv.indexOf('--' + name); return i < 0 ? fallback : process.argv[i + 1]; };
const out = option('out'), base = option('zips').replace(/\/*$/, '/'), repo = option('repo'), dir = option('dir').replace(/\/+$/, '');
if (!out || base === '/') { console.error('Usage: node build.mjs --out <folder> --zips <address>'); process.exit(1); }

// What a pack may hold.
const KEPT = new Set(['.xml', '.css', '.svg', '.png', '.jpg', '.jpeg', '.webp', '.gif', '.cur', '.woff', '.woff2', '.ttf', '.otf', '.txt', '.md', '.json', '.luau', '.lua', '.csv']);
const PLAIN = ['license', 'licence', 'copying', 'readme', 'notice', 'authors', 'ofl'];
const files = (folder, rel = '') => readdirSync(join(folder, rel)).sort().flatMap(name => {
  if (name.startsWith('.')) return [];
  const path = rel ? rel + '/' + name : name;
  if (statSync(join(folder, path)).isDirectory()) return files(folder, path);
  return KEPT.has(extname(name).toLowerCase()) || PLAIN.includes(name.toLowerCase()) ? [path] : [];
});

function zip(entries) {
  const parts = [], central = [];
  let at = 0;
  for (const {name, data} of entries) {
    const packed = deflateRawSync(data, {level: 9}), store = packed.length >= data.length, body = store ? data : packed;
    const head = Buffer.alloc(30);
    head.writeUInt32LE(0x04034b50, 0); head.writeUInt16LE(20, 4); head.writeUInt16LE(0x0800, 6); head.writeUInt16LE(store ? 0 : 8, 8);
    head.writeUInt16LE(0, 10); head.writeUInt16LE(0x5c21, 12);          // 2026-01-01 00:00
    head.writeUInt32LE(crc32(data), 14); head.writeUInt32LE(body.length, 18); head.writeUInt32LE(data.length, 22);
    const label = Buffer.from(name, 'utf8');
    head.writeUInt16LE(label.length, 26);
    const entry = Buffer.alloc(46);
    entry.writeUInt32LE(0x02014b50, 0); entry.writeUInt16LE(20, 4); head.copy(entry, 6, 4, 30); entry.writeUInt32LE(at, 42);
    central.push(entry, label); parts.push(head, label, body);
    at += 30 + label.length + body.length;
  }
  const list = Buffer.concat(central), end = Buffer.alloc(22);
  end.writeUInt32LE(0x06054b50, 0); end.writeUInt16LE(entries.length, 8); end.writeUInt16LE(entries.length, 10); end.writeUInt32LE(list.length, 12); end.writeUInt32LE(at, 16);
  return Buffer.concat([...parts, list, end]);
}

const attribute = (tag, name) => { const m = tag.match(new RegExp('\\s' + name + '\\s*=\\s*(?:"([^"]*)"|\'([^\']*)\')')); return plain(m ? m[1] ?? m[2] : ''); };
const plain = text => text.replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&apos;/g, "'").replace(/&amp;/g, '&').trim();

const list = JSON.parse(readFileSync(join(here, 'plugins.json'), 'utf8')).plugins;
rmSync(join(out, 'zips'), {recursive: true, force: true});
mkdirSync(join(out, 'zips'), {recursive: true});
const plugins = [];
for (const {id, path = id, category} of list) {     // a new plugin: add {"id": …, "category": …} to plugins.json
  const folder = join(here, path);
  const manifest = readFileSync(join(folder, 'manifest.xml'), 'utf8').replace(/<!--[\s\S]*?-->/g, '').replace(/<!\[CDATA\[[\s\S]*?\]\]>/g, '');
  const root = manifest.match(/<(qnotePlugin|qgraphPlugin)\b[^>]*>/);
  if (!root || attribute(root[0], 'id') !== id) throw Error(id + ': manifest.xml has another id');
  const names = files(folder);
  for (const [, named] of manifest.matchAll(/\sfile="([^"]*)"/g)) for (const f of named.trim().split(/\s+/)) if (!names.includes(f)) throw Error(id + ': manifest.xml names ' + f + ', which is not there');
  if (!names.some(n => PLAIN.some(p => n.toLowerCase().split('/').pop().startsWith(p)))) throw Error(id + ': no licence file');
  const count = tag => (manifest.match(new RegExp('<' + tag + '[\\s>/]', 'g')) || []).length;
  const data = zip(names.map(name => ({name: id + '/' + name, data: readFileSync(join(folder, name))})));
  const version = attribute(root[0], 'version'), file = `${id}-${version}.zip`;
  writeFileSync(join(out, 'zips', file), data);
  plugins.push({id, name: attribute(root[0], 'name') || id, version, author: attribute(root[0], 'author'), app: root[1] === 'qgraphPlugin' ? 'qochart' : 'qnote', category,
    description: plain((manifest.match(/<description>([\s\S]*?)<\/description>/) || [])[1] || '').replace(/\s+/g, ' '),
    contents: {themes: count('theme'), fonts: count('font'), pointers: count('cursors'), templates: count('template'), programs: count('program'), blocks: count('node')},
    zip: base + file, bytes: data.length, sha256: createHash('sha256').update(data).digest('hex'), ...(repo ? {repo, dir: dir ? dir + '/' + path : path} : {})});
  console.log(`${file}: ${names.length} files, ${Math.ceil(data.length / 1024)} KB`);
}
writeFileSync(join(out, 'catalog.json'), JSON.stringify({about: 'The plugins QOQORO offers under Plugins → Browse. A download is unpacked only when it matches its sha256.', plugins}, null, 2) + '\n');
console.log(`catalog.json: ${plugins.length} plugins`);
