// Makes FunnyBeeMacro.exe. Usage: npm i resedit pe-library   then   node exe/build.mjs path/to/AutoHotkey64.exe
// The engine is the official AutoHotkey 2.0.36 (GPL-2.0), its hash is checked. Our part is Boot.ahk and the packed macro.
import fs from 'fs'; import path from 'path'; import crypto from 'crypto'; import { createRequire } from 'module';
const require = createRequire(path.join(process.cwd(), 'x.js'));
const PELib = require('pe-library'), ResEdit = require('resedit');
const root = path.resolve(path.dirname(new URL(import.meta.url).pathname), '..');
const engine = fs.readFileSync(process.argv[2]);
if (crypto.createHash('sha256').update(engine).digest('hex') !== '75e70fa0a996a680358d2f09a9151f01a4a77e443ca241cbd54296a065afbafe') throw 'Wrong AutoHotkey64.exe';
const list = fs.readFileSync(root + '/latest.txt', 'utf8').trim().split('\n'), version = list[0].replace('version ', '').trim();
const files = list.slice(1).map(l => {
  const [sum, name] = l.trim().split(' '), data = fs.readFileSync(path.join(root, name));
  if (crypto.createHash('sha256').update(data).digest('hex') !== sum) throw name + ' is not what latest.txt says';
  return { name, data };
});
const head = Buffer.from(['version ' + version, ...files.map(f => f.data.length + ' ' + f.name)].join('\n') + '\n');
const len = Buffer.alloc(4); len.writeUInt32LE(head.length);
const pack = Buffer.concat([len, head, ...files.map(f => f.data)]);
const script = Buffer.from('; <COMPILER: v2.0.36>\n' + fs.readFileSync(root + '/exe/Boot.ahk', 'utf8'));
const exe = PELib.NtExecutable.from(engine), res = PELib.NtExecutableResource.from(exe), ab = b => b.buffer.slice(b.byteOffset, b.byteOffset + b.length);
const put = (id, b) => res.entries.push({ type: 10, id, lang: 1033, codepage: 0, bin: ab(b) });
put(1, script); put('PACK', pack);
const ico = ResEdit.Data.IconFile.from(fs.readFileSync(root + '/bee.ico'));
for (const g of ResEdit.Resource.IconGroupEntry.fromEntries(res.entries))
  ResEdit.Resource.IconGroupEntry.replaceIconsForResource(res.entries, g.id, g.lang, ico.icons.map(i => i.data));
const vi = ResEdit.Resource.VersionInfo.fromEntries(res.entries)[0], nums = (version + '.0.0').split('.').slice(0, 4).map(Number);
vi.setFileVersion(...nums, 1033); vi.setProductVersion(...nums, 1033);
for (const l of vi.getAllLanguagesForStringValues()) vi.setStringValues(l, { FileDescription: 'Funny Bee Macro', ProductName: 'Funny Bee Macro', InternalName: 'FunnyBeeMacro', OriginalFilename: 'FunnyBeeMacro.exe',
  CompanyName: 'Funny Bee Macro', LegalCopyright: 'GPL-3.0. Engine: AutoHotkey, GPL-2.0. Credits: Natro Macro', FileVersion: version, ProductVersion: version });
vi.outputToResourceEntries(res.entries); res.outputResource(exe);
fs.writeFileSync(root + '/FunnyBeeMacro.exe', Buffer.from(exe.generate())); console.log('FunnyBeeMacro.exe', version, files.length + ' files');
