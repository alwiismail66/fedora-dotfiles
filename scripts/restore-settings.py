#!/usr/bin/python3
"""Preview compatible captured settings. Never install/enable extensions or reset desktop."""
from pathlib import Path
import argparse,json,datetime,os,subprocess
from gi.repository import Gio,GLib
p=argparse.ArgumentParser(description=__doc__);p.add_argument('component',choices=['nemo','gnome']);p.add_argument('--apply',action='store_true');a=p.parse_args();root=Path(__file__).resolve().parents[1];source=Gio.SettingsSchemaSource.get_default();records=[]
if a.component=='nemo':records=[(None,None,json.loads((root/'apps/nemo/settings.json').read_text())['schemas'])]
else:
 major=subprocess.check_output(['gnome-shell','--version'],text=True).strip().rsplit(' ',1)[-1].split('.')[0]
 for saved in json.loads((root/'desktop/gnome/extensions.json').read_text())['extensions']:
  uuid=saved['uuid'];path=next((x for x in [Path.home()/'.local/share/gnome-shell/extensions'/uuid,Path('/usr/share/gnome-shell/extensions')/uuid] if (x/'metadata.json').exists()),None)
  if path is None:print('SKIP not installed:',uuid);continue
  meta=json.loads((path/'metadata.json').read_text())
  if major not in map(str,meta.get('shell-version',[])):print('SKIP declared incompatible:',uuid);continue
  directory=path/'schemas';ss=Gio.SettingsSchemaSource.new_from_directory(str(directory),source,False) if (directory/'gschemas.compiled').exists() else source
  records.append((uuid,ss,saved['schemas']))
changes=[];before=[]
for uuid,ss,schemas in records:
 for saved in schemas:
  schema=(ss or source).lookup(saved['id'],True)
  if schema is None or schema.get_path() is None:print('SKIP missing/relocatable schema:',saved['id']);continue
  settings=Gio.Settings.new_full(schema,None,None)
  for key,text in saved['user_values'].items():
   if not schema.has_key(key):print('SKIP removed key:',key);continue
   sk=schema.get_key(key)
   try:value=GLib.Variant.parse(sk.get_value_type(),text,None,None)
   except Exception:print('SKIP changed type:',key);continue
   if not sk.range_check(value) or not settings.is_writable(key):print('SKIP range/locked:',key);continue
   previous=settings.get_user_value(key)
   if previous is not None and previous.equal(value):continue
   changes.append((settings,key,value));before.append({'uuid':uuid,'schema':schema.get_id(),'key':key,'previous':previous.print_(True) if previous is not None else None})
   print('SET',schema.get_id(),key)
if not a.apply:
 print('PREVIEW ONLY; no settings applied. Add --apply only after review.');raise SystemExit(0)
if os.geteuid()==0:raise SystemExit('Run as desktop user, not root.')
backup=Path.home()/'.local/state/fedora-setup-before'/datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f');backup.mkdir(parents=True,mode=0o700);(backup/'previous-values.json').write_text(json.dumps(before,indent=2))
for settings,key,value in changes:
 if not settings.set_value(key,value):raise SystemExit('Setting write failed: '+key)
Gio.Settings.sync();print('Applied',len(changes),'settings. Previous values:',backup)
