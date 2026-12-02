import assert from 'node:assert/strict';
import {pathToFileURL} from 'node:url';
const m=await import(pathToFileURL(process.argv[2]+'/build/ui/modernIcons.js'));
const {modernIcon:icon,...maps}=m;
const fallback='?';
for(const [name,map] of Object.entries(maps)){
 assert.ok(Object.keys(map).length>0,name);
 for(const glyph of Object.values(map)) assert.match(glyph,/^[\uE000-\uF8FF\u{F0000}-\u{FFFFD}\u{100000}-\u{10FFFD}]$/u);
}
for(const cmd of ['git','docker','node','python','php','cargo','ssh','psql','dnf']) assert.notEqual(icon(cmd,'subcommand',fallback,cmd[0]),fallback);
assert.ok(new Set(['git','docker','python','php','cargo','ssh'].map(n=>icon(n,'subcommand',fallback,n[0]))).size>=6);
assert.equal(icon('test','subcommand',fallback,'npm '),m.verbsIcons.test);
assert.equal(icon('build','subcommand',fallback,'npm run '),m.verbsIcons.build);
assert.equal(icon('example.blade.php','file',fallback,'cat '),m.extensionsIcons['blade.php']);
assert.equal(icon('a.tar.gz','file',fallback,'cat '),m.extensionsIcons['tar.gz']);
assert.equal(icon('package.json','file',fallback,'cat '),m.filesIcons['package.json']);
assert.equal(icon('node_modules/','folder',fallback,'cd '),m.foldersIcons.node_modules);
assert.equal(icon('unknown','folder',fallback,'cd '),fallback);
assert.equal(icon('unknown','subcommand',fallback,'u'),fallback);
assert.equal(icon('test','arg',fallback,'echo '),fallback);
console.log('CATALOG_PASS: glyph validity, command variation, verbs, filenames, compound extensions, folders, safe fallback');
