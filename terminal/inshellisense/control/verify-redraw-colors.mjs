import assert from 'node:assert/strict';
import {pathToFileURL} from 'node:url';
import fs from 'node:fs';
const root=process.argv[2];
const {ISTerm}=await import(pathToFileURL(root+'/build/isterm/pty.js'));
const colors=new Set(['#000000','#000001','#00000f','#000100','#010000','#020613','#ffffff','#1a3bdb']);
if(process.argv[3]){
 const walk=x=>{if(typeof x==='string'&&/^#[\da-f]{6}$/i.test(x))colors.add(x);else if(x&&typeof x==='object')Object.values(x).forEach(walk)};
 walk(JSON.parse(fs.readFileSync(process.argv[3],'utf8')));
}
const rgb=v=>`${(v>>>16)&255};${(v>>>8)&255};${v&255}`;
for(const hex of colors){
 const c=parseInt(hex.slice(1),16);
 const cell={isBgDefault:()=>false,isBgPalette:()=>false,getBgColor:()=>c,isFgDefault:()=>false,isFgPalette:()=>false,getFgColor:()=>c};
 assert.equal(ISTerm.prototype._getAnsiColors.call({},cell),`\x1b[48;2;${rgb(c)}m\x1b[38;2;${rgb(c)}m`,hex);
}
for(const index of [0,1,7,15,54,255]){
 const cell={isBgDefault:()=>false,isBgPalette:()=>true,getBgColor:()=>index,isFgDefault:()=>false,isFgPalette:()=>true,getFgColor:()=>index};
 assert.equal(ISTerm.prototype._getAnsiColors.call({},cell),`\x1b[48;5;${index}m\x1b[38;5;${index}m`);
}
assert.equal(ISTerm.prototype._getAnsiColors.call({},{isBgDefault:()=>true,isFgDefault:()=>true}),'\x1b[49m\x1b[39m');
console.log(`TRUECOLOR_PASS: ${colors.size} RGB colors preserved; indexed/default colors unchanged`);
