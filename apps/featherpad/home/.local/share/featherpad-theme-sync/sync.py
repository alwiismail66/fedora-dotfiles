#!/usr/bin/python3
"""Synchronize private FeatherPad Qt/editor colors with GNOME, between sessions."""
from pathlib import Path
import argparse, configparser, io, os, re, subprocess, tempfile
from gi.repository import Gio, GLib

APP='com.github.FeatherPad'

def editor_settings(text,dark):
    # Preserve Qt INI escaping and unrelated settings; use softer editor backgrounds.
    values={'darkColorScheme':str(dark).lower(),'darkBgColorValue':'24','lightBgColorValue':'242'}
    lines=text.splitlines(keepends=True);section=None;seen=set();out=[];had_text=False
    def remaining():
        for key,value in values.items():
            if key not in seen:out.append(key+'='+value+'\n');seen.add(key)
    for line in lines:
        match=re.match(r'^\[([^]]+)\]\s*$',line.strip())
        if match:
            if section=='text':remaining()
            section=match.group(1)
            if section=='text':had_text=True
        if section=='text':
            key=line.split('=',1)[0].strip()
            if key in values:line=key+'='+values[key]+'\n';seen.add(key)
        out.append(line)
    if section=='text':remaining()
    elif not had_text:out.append('\n[text]\n');remaining()
    return ''.join(out)

def palette_settings(existing,scheme_text):
    current=configparser.ConfigParser(interpolation=None,strict=False);current.optionxform=str
    current.read_string(existing or '')
    scheme=configparser.ConfigParser(interpolation=None,strict=False);scheme.optionxform=str;scheme.read_string(scheme_text)
    # Drop the previous palette's sections, including stale inactive-header colors.
    for section in list(current.sections()):
        if section.startswith('Colors:') or section.startswith('ColorEffects:'):current.remove_section(section)
    for section in scheme.sections():
        if section.startswith('Colors:') or section.startswith('ColorEffects:'):
            if not current.has_section(section):current.add_section(section)
            for key,value in scheme[section].items():current[section][key]=value
    if not current.has_section('General'):current.add_section('General')
    current['General']['ColorScheme']=scheme.get('General','ColorScheme',fallback=scheme.get('General','Name',fallback='Breeze'))
    out=io.StringIO();current.write(out,space_around_delimiters=False);return out.getvalue()

def atomic_write(path,text):
    if path.exists() and path.read_text()==text:return
    path.parent.mkdir(parents=True,exist_ok=True)
    fd,tmp=tempfile.mkstemp(prefix='.'+path.name,dir=path.parent)
    try:
        with os.fdopen(fd,'w') as f:f.write(text)
        os.replace(tmp,path)
    finally:
        if os.path.exists(tmp):os.unlink(tmp)

class Sync:
    def __init__(self,config=None,schemes=None):
        self.config=config or Path.home()/'.var/app'/APP/'config'
        self.schemes=schemes or Path.home()/'.local/share/featherpad-theme-sync/palettes'
        self.settings=Gio.Settings.new('org.gnome.desktop.interface')
        self.pending=None;self.timer=0;self.retry=0;self.monitors=[]
    def running(self):
        p=subprocess.run(['flatpak','ps','--columns=application'],capture_output=True,text=True,timeout=5,check=True)
        return APP in p.stdout.splitlines()
    def apply(self,check_running=True):
        dark=self.settings.get_string('color-scheme')=='prefer-dark'
        if check_running and self.running():
            if self.pending!=dark:print('FeatherPad theme: waiting for app to close; requested dark='+str(dark),flush=True)
            self.pending=dark
            if not self.retry:self.retry=GLib.timeout_add_seconds(2,self.retry_pending)
            return False
        scheme=self.schemes/('W3CDesignDark.colors' if dark else 'W3CDesignLight.colors')
        kde=self.config/'kdeglobals';fp=self.config/'featherpad/fp.conf'
        atomic_write(kde,palette_settings(kde.read_text() if kde.exists() else '',scheme.read_text()))
        atomic_write(fp,editor_settings(fp.read_text() if fp.exists() else '',dark))
        for variant in ['dark','light']:
            syntax=self.schemes.parent/'syntax'/('fp_'+variant+'_syntax_colors.conf')
            if syntax.exists():atomic_write(self.config/'featherpad'/syntax.name,syntax.read_text())
        if self.pending is not None:print('FeatherPad theme applied for next launch: dark='+str(dark),flush=True)
        self.pending=None
        return True
    def retry_pending(self):
        try:
            if self.pending is None or self.apply():self.retry=0;return GLib.SOURCE_REMOVE
        except Exception as e:print('FeatherPad theme retry:',e,flush=True)
        return GLib.SOURCE_CONTINUE
    def queue(self,*args):
        if not self.timer:self.timer=GLib.timeout_add(150,self.flush)
    def flush(self):
        self.timer=0
        try:self.apply()
        except Exception as e:print('FeatherPad theme sync error:',e,flush=True)
        return GLib.SOURCE_REMOVE
    def watch(self):
        self.settings.connect('changed::color-scheme',self.queue)
        # Reapply after the editor writes its saved settings on exit.
        directory=self.config/'featherpad';directory.mkdir(parents=True,exist_ok=True)
        monitor=Gio.File.new_for_path(str(directory)).monitor_directory(Gio.FileMonitorFlags.NONE,None)
        monitor.connect('changed',self.queue);self.monitors.append(monitor)
        self.apply()
        GLib.MainLoop().run()

if __name__=='__main__':
    parser=argparse.ArgumentParser();parser.add_argument('--once',action='store_true');args=parser.parse_args()
    s=Sync()
    if args.once:s.apply()
    else:s.watch()
