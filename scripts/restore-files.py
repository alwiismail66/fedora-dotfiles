#!/usr/bin/env python3
"""Preview/copy one component; never install packages, enable services, or change dconf."""
from pathlib import Path
import argparse,json,hashlib,shutil,datetime,os
p=argparse.ArgumentParser(description=__doc__);p.add_argument('component',choices=['wezterm','zsh','oh-my-posh','tmux','inshellisense','micro','pgcli','nemo','featherpad']);p.add_argument('--target',type=Path,default=Path.home());p.add_argument('--apply',action='store_true');p.add_argument('--accept-host-paths',action='store_true',help='Acknowledge manual HOME/dependency review for another target');a=p.parse_args()
root=Path(__file__).resolve().parents[1];m=json.loads((root/'manifest.json').read_text());target=a.target.absolute();entries=[x for x in m['files'] if x['component']==a.component and x['target']]
if target.is_symlink():raise SystemExit('Refusing symlink target')
backup=target/'.fedora-setup-before'/datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f')
for x in entries:
 src=root/x['file'];rel=Path(x['target']);dst=target/rel
 if rel.is_absolute() or '..' in rel.parts:raise SystemExit('Unsafe destination')
 if hashlib.sha256(src.read_bytes()).hexdigest()!=x['sha256']:raise SystemExit('Manifest mismatch: '+x['file'])
 for path in [dst,*dst.parents]:
  if path==target.parent:break
  if path.is_symlink():raise SystemExit('Refusing existing symlink: '+str(path))
 if dst.exists() and not dst.is_file():raise SystemExit('Destination is not a regular file')
 print(('COPY ' if a.apply else 'PREVIEW ')+x['target'])
if not a.apply:raise SystemExit(0)
if str(target)!=m['source_home'] and not a.accept_host_paths:raise SystemExit('Review docs/portability.md, then explicitly acknowledge --accept-host-paths. No files written.')
for x in entries:
 src=root/x['file'];dst=target/x['target'];dst.parent.mkdir(parents=True,exist_ok=True)
 if dst.exists():
  old=backup/x['target'];old.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(dst,old)
 shutil.copy2(src,dst)
print('Copied',len(entries),'files; previous files:',backup)
print('No packages installed, dconf changed, or services enabled. Read component instructions.')
