// Both platforms ship the same gameplay source and release version.
const fs = require('fs'), path = require('path');
const root = path.resolve(__dirname, '..');
const read = p => fs.readFileSync(path.join(root, p), 'utf8');
const project = read('game/project.godot'), presets = read('game/export_presets.cfg');
const version = project.match(/^config\/version="([^"]+)"/m)[1];
const checks = [
  [project.match(/^config\/version\.android="([^"]+)"/m)?.[1], version],
  [presets.match(/^version\/name="([^"]+)"/m)?.[1], version],
  [presets.match(/^application\/file_version="([^"]+)"/m)?.[1], version + '.0'],
  [presets.match(/^application\/product_version="([^"]+)"/m)?.[1], version + '.0'],
  [read('game/game.gd').match(/const VERSION\s*:?=\s*"([^"]+)"/)?.[1], version],
];
for (const [actual, expected] of checks) if (actual !== expected) throw Error(`Release version mismatch: ${actual} != ${expected}`);
if (!presets.includes(`../dist/Moon-Patrol-HD-${version}-Android-ROM-Import.apk`)) throw Error('Android output version mismatch');
console.log(`VERSION PARITY PASS: Windows and Android ${version}, shared game/game.gd`);

