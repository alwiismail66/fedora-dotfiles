#!/usr/bin/env python3
"""Build and validate a new isolated candidate. Never activate it automatically."""
from pathlib import Path
import argparse,shutil,subprocess,os,json
p=argparse.ArgumentParser(description=__doc__);p.add_argument('--node-root',required=True,type=Path);p.add_argument('--output',required=True,type=Path);p.add_argument('--apply',action='store_true');a=p.parse_args()
root=Path(__file__).resolve().parents[1];src=root/'terminal/inshellisense/source';control=root/'terminal/inshellisense/control';out=a.output.absolute();runtime=a.node_root.resolve();node=runtime/'bin/node'
if out.exists():raise SystemExit('Output must not exist; preserving existing files.')
major=int(subprocess.check_output([node,'-p','process.versions.node.split(".")[0]'],text=True).strip())
if not 18<=major<23:raise SystemExit('Source package engines requires Node >=18 <23.')
print('Candidate:',out,'Runtime:',runtime,'npm ci requires registry access/native build prerequisites.')
if not a.apply:raise SystemExit(0)
shutil.copytree(src,out)
env={**os.environ,'PATH':str(runtime/'bin')+':'+os.environ.get('PATH',''),'FORCE_COLOR':'3','IS_THEME_CONFIG':str(control/'theme.toml'),'IS_THEME_DATA':str(out/'.theme-data')}
def run(*args,tests=False):
 e=env.copy()
 if tests:e.pop('IS_THEME_CONFIG',None);e.pop('IS_THEME_DATA',None)
 subprocess.run(args,cwd=out,env=e,check=True)
run(str(runtime/'bin/npm'),'ci','--no-audit','--no-fund')
run(str(runtime/'bin/npm'),'run','build')
run(str(runtime/'bin/npm'),'test','--','--runInBand',*['src/tests/utils/'+x+'.test.ts' for x in ['config','ui','constants','suggestionManager','suggestionRenderer','suggestionManagerAlternateBuffer']],tests=True)
run(str(node),str(out/'build/index.js'),'init','zsh')
for name in ['theme','redraw-colors','foreground','path-commands','modern-icons','neon']:run(str(node),str(control/('verify-'+name+'.mjs')),str(out))
print('Validated candidate:',out,'Read terminal/inshellisense/README.md before activation.')
