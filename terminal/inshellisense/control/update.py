#!/usr/bin/env python3
"""Build a candidate, validate, then switch current; leave current intact on failure."""
import os,sys,subprocess,pathlib,datetime
base=pathlib.Path(__file__).resolve().parent
ref=sys.argv[1] if len(sys.argv)>1 else 'main'
if ref.startswith('-'):raise SystemExit('Invalid ref')
release=base/'releases'/datetime.datetime.now().strftime('%Y%m%d-%H%M%S')
env=os.environ.copy();env.update(PATH=str(base/'runtime/bin')+':'+env.get('PATH',''),IS_THEME_CONFIG=str(base/'theme.toml'),IS_THEME_DATA=str(release/'.theme-data'),FORCE_COLOR='3')
def run(*args):
 test_env=env.copy()
 if args[:2]==('npm','test'):
  test_env.pop('IS_THEME_CONFIG',None)
  test_env.pop('IS_THEME_DATA',None)
 subprocess.run(args,cwd=release,env=test_env,check=True)
release.parent.mkdir(exist_ok=True)
subprocess.run(['git','clone','--depth','1','--branch',ref,'https://github.com/microsoft/inshellisense.git',str(release)],check=True)
run('git','apply','--check',str(base/'theme.patch'))
run('git','apply',str(base/'theme.patch'))
run('npm','ci','--no-audit','--no-fund')
run('npm','run','build')
run('npm','test','--','--runInBand','src/tests/utils/config.test.ts','src/tests/utils/ui.test.ts','src/tests/utils/constants.test.ts','src/tests/utils/suggestionManager.test.ts','src/tests/utils/suggestionRenderer.test.ts','src/tests/utils/suggestionManagerAlternateBuffer.test.ts')
run('node',str(release/'build/index.js'),'init','zsh')
run('node',str(base/'verify-theme.mjs'),str(release))
run('node',str(base/'verify-redraw-colors.mjs'),str(release))
run('node',str(base/'verify-foreground.mjs'),str(release))
run('node',str(base/'verify-path-commands.mjs'),str(release))
run('node',str(base/'verify-modern-icons.mjs'),str(release))
run('node',str(base/'verify-neon.mjs'),str(release))
run('node',str(release/'build/index.js'),'complete','git ch')
old=(base/'current').resolve();(base/'previous-path.txt').write_text(str(old))
tmp=base/'current.next';tmp.symlink_to(release,target_is_directory=True);os.replace(tmp,base/'current')
print('Activated:',release,'Previous:',old)
