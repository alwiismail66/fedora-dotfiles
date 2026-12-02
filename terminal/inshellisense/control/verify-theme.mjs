import assert from 'node:assert/strict';
import {pathToFileURL} from 'node:url';
const root=process.argv[2];
const {loadConfig,getConfig}=await import(pathToFileURL(root+'/build/utils/config.js'));
const {renderBox}=await import(pathToFileURL(root+'/build/ui/utils.js'));
const chalk=(await import(pathToFileURL(root+'/node_modules/chalk/source/index.js'))).default;
await loadConfig({error:message=>{throw Error(message)}});
const theme = getConfig();
const box=renderBox([chalk.bgHex(theme.activeSuggestionBackgroundColor)('ab')],4).join('\n');
const rgb = hex => hex.slice(1).match(/../g).map(v=>parseInt(v,16)).join(';');
for (const [prefix,color] of [['38;2;',theme.popupBorderColor],['48;2;',theme.popupBackgroundColor],['38;2;',theme.popupForegroundColor],['48;2;',theme.activeSuggestionBackgroundColor]]) {
 assert.match(color,/^#[0-9a-f]{6}$/i);
 assert.ok(box.includes(prefix+rgb(color)),color);
}
assert.ok(box.includes('╭')); assert.ok(box.includes('╯'));
console.log('THEME_PASS: border, panel, foreground, selection preserved, rounded corners');

const {initializeRuntime}=await import(pathToFileURL(root+'/build/runtime/initialize.js'));
const {getSuggestions}=await initializeRuntime('zsh');
const suggestions=await getSuggestions('git ch','/tmp','zsh');
assert.ok(suggestions.suggestions.length>0);
assert.ok(suggestions.suggestions.every(r=>r.icon==='\uf489'));
console.log('ICONS_PASS: runtime with user configuration emits Nerd Font command glyphs');

for (const command of ['cd ', 'cat ']) {
 const blob=await getSuggestions(command,root,'zsh');
 const paths=blob.suggestions.filter(r=>r.type==='file'||r.type==='folder');
 assert.ok(paths.length>0);
 assert.ok(paths.every(r=>r.icon===(r.type==='folder'?'\uf07b':'\uf15b')));
}
console.log('FILE_ICONS_PASS: cd/cat folder and file glyphs');

const rootCommands=await getSuggestions('c',root,'zsh');
assert.ok(rootCommands.suggestions.some(r=>r.name==='cat'));
assert.ok(rootCommands.suggestions.every(r=>r.icon==='\uf489'||r.icon==='\uf0e7'));
console.log('ROOT_ICONS_PASS: command-prefix suggestions use Nerd Font icons');
