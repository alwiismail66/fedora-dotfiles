#!/usr/bin/env python3
"""Copy allowlisted live files into this repository; never restore, commit or push."""
from pathlib import Path
import argparse,ast,configparser,datetime,fcntl,hashlib,json,os,re,stat,sys,tempfile,tomllib

COMPONENTS = ('oh-my-posh','wezterm','zsh','tmux','micro','pgcli','nemo','featherpad','inshellisense-theme')
LIMIT = 2 * 1024 * 1024

class CaptureError(Exception):
    pass

def digest(data):
    return hashlib.sha256(data).hexdigest()

def inside(base, relative):
    rel = Path(relative)
    if rel.is_absolute() or '..' in rel.parts:
        raise CaptureError('Unsafe relative path: ' + str(relative))
    path = base / rel
    if not path.resolve().is_relative_to(base.resolve()):
        raise CaptureError('Path escapes allowed directory: ' + str(relative))
    return path

def regular(path):
    if not path.is_file() or path.stat().st_size > LIMIT:
        raise CaptureError('Missing, nonregular or oversized file: ' + str(path))
    data = path.read_bytes()
    if len(data) > LIMIT:
        raise CaptureError('Oversized/binary file: ' + str(path))
    return data, stat.S_IMODE(path.stat().st_mode)

def _split_eol(line):
    if line.endswith('\r\n'):
        return line[:-2], '\r\n'
    if line.endswith('\n') or line.endswith('\r'):
        return line[:-1], line[-1]
    return line, ''

def sanitize(data, path, saved=None):
    """Strip FeatherPad runtime state while preserving key casing, order, and EOL."""
    if path.name not in ('fp.conf', 'kdeglobals'):
        return data
    try:
        text = data.decode('utf-8')
    except UnicodeDecodeError:
        return data
    lines = text.splitlines(keepends=True)
    if path.name == 'fp.conf':
        saved_window = {}
        if saved is not None:
            try:
                saved_section = ''
                for raw in saved.decode('utf-8').splitlines(keepends=True):
                    content, _ = _split_eol(raw)
                    stripped = content.strip()
                    if stripped.startswith('[') and stripped.endswith(']'):
                        saved_section = stripped[1:-1].strip().lower()
                    elif saved_section == 'window' and '=' in content and not stripped.startswith(('#', ';')):
                        key = content.split('=', 1)[0].strip().lower()
                        if key in ('max', 'size'):
                            saved_window[key] = content
            except UnicodeDecodeError:
                pass
        history_keys = ('recentfiles', 'lastfiles', 'searchhistory', 'replacehistory')
        section = ''
        out = []
        for raw in lines:
            content, eol = _split_eol(raw)
            stripped = content.strip()
            if stripped.startswith('[') and stripped.endswith(']'):
                section = stripped[1:-1].strip().lower()
                out.append(raw)
            elif '=' in content and not stripped.startswith(('#', ';')):
                lhs, _ = content.split('=', 1)
                key = lhs.strip().lower()
                if key in history_keys:
                    out.append(lhs + '=' + eol)
                elif section == 'window' and key in ('max', 'size') and key in saved_window:
                    out.append(saved_window[key] + eol)
                else:
                    out.append(raw)
            else:
                out.append(raw)
        return ''.join(out).encode('utf-8')
    # kdeglobals: strip [KFileDialog Settings] section up to next header or EOF.
    out = []
    skipping = False
    for raw in lines:
        content, _ = _split_eol(raw)
        stripped = content.strip()
        if stripped.startswith('[') and stripped.endswith(']'):
            if stripped == '[KFileDialog Settings]':
                skipping = True
                continue
            skipping = False
        if skipping:
            continue
        out.append(raw)
    if skipping:
        while out and _split_eol(out[-1])[0].strip() == '':
            out.pop()
    return ''.join(out).encode('utf-8')

def validate(data, path):
    if b'\0' in data:
        raise CaptureError('Binary file requires manual review: ' + str(path))
    try:
        text = data.decode('utf-8')
    except UnicodeDecodeError:
        raise CaptureError('Not UTF-8 text: ' + str(path))
    patterns = [r'-----BEGIN (?:OPENSSH |RSA |EC |DSA |ENCRYPTED )?PRIVATE KEY-----',
                r'\b(?:gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}|sk-proj-[A-Za-z0-9_-]{30,}|AKIA[0-9A-Z]{16})\b']
    if any(re.search(pattern, text) for pattern in patterns):
        raise CaptureError('Credential/private-key pattern detected: ' + str(path))
    active = '\n'.join(line for line in text.splitlines() if not line.lstrip().startswith(('#',';')))
    if re.search(r'postgres(?:ql)?://[^\s/:]+:[^\s/@]+@', active):
        raise CaptureError('Database credential URI detected: ' + str(path))
    if re.search(r'(?im)^\s*(?:export\s+)?(?:password|passwd|api[_-]?key|access[_-]?token|secret[_-]?key)\s*=\s*[\"\']?[^\s\"\'<>]', active):
        raise CaptureError('Sensitive assignment requires manual review: ' + str(path))
    if path.suffix == '.py':
        ast.parse(text, filename=str(path))
    if path.suffix == '.toml':
        tomllib.loads(text)
    if path.suffix == '.json':
        try:
            json.loads(text)
        except ValueError as error:
            raise CaptureError('Invalid JSON: ' + str(path)) from error
    if path.name == 'config' and path.parent.name == 'pgcli':
        config = configparser.ConfigParser(interpolation=None, strict=False)
        config.read_string(text)
        for section in ('alias_dsn','ssh tunnels','dsn ssh tunnels','named queries','init-commands','alias_dsn.init-commands'):
            if config.has_section(section) and list(config[section].items()):
                raise CaptureError('pgcli connection/query/tunnel settings need manual review: ' + section)
    if path.name == 'fp.conf':
        config = configparser.ConfigParser(interpolation=None, strict=False)
        config.read_string(text)
        for section in config.sections():
            for key, value in config[section].items():
                if key.lower() in ('recentfiles','lastfiles','searchhistory','replacehistory') and value.strip(' \"'):
                    raise CaptureError('FeatherPad personal history requires manual review: ' + key)

def atomic_write(path, data, mode):
    fd, name = tempfile.mkstemp(prefix='.capture-tmp-', dir=path.parent)
    try:
        with os.fdopen(fd, 'wb') as stream:
            stream.write(data)
            stream.flush()
            os.fsync(stream.fileno())
        os.chmod(name, mode)
        os.replace(name, path)
    finally:
        if os.path.exists(name):
            os.unlink(name)

def capture(root, home, component, apply):
    manifest_path = root / 'manifest.json'
    original_manifest = manifest_path.read_bytes()
    manifest = json.loads(original_manifest)
    selected = [entry for entry in manifest['files'] if entry['component'] == component and entry.get('target')]
    if component == 'inshellisense-theme':
        selected = [entry for entry in manifest['files'] if entry['component'] == 'inshellisense-control' and entry['file'].endswith('/theme.toml')]
    if not selected:
        raise CaptureError('No allowlisted files for this component')
    changes = []
    destinations = set()
    for entry in selected:
        relative_source = entry.get('target')
        if component == 'inshellisense-theme':
            relative_source = '.local/share/inshellisense-themed/theme.toml'
        source = inside(home, relative_source)
        dest = inside(root, entry['file'])
        # Repository payload paths must not be symlinks, including parent directories.
        if any(p.is_symlink() for p in [dest, *dest.parents] if p == root or root in p.parents):
            raise CaptureError('Repository payload uses a symlink: ' + entry['file'])
        if dest in destinations:
            raise CaptureError('Duplicate manifest destination')
        destinations.add(dest)
        raw_live, mode = regular(source)
        if mode & 0o7000:
            raise CaptureError('Special permission bits require manual review: ' + str(source))
        saved, saved_mode = regular(dest)
        live = sanitize(raw_live, source, saved)
        if live == saved and mode == saved_mode and entry['sha256'] == digest(saved):
            continue
        validate(live, source)
        if digest(saved) != entry['sha256'] and (saved != live or saved_mode != mode):
            raise CaptureError('Repository file has unsynced edits; resolve before capture: ' + entry['file'])
        # Guard against a changed source during preflight; no source file is written.
        changes.append((dest, saved, saved_mode, raw_live, live, mode, source, entry))
        entry.update(sha256=digest(live), original_sha256=digest(live), mode=mode, source=str(source))
    for dest, saved, saved_mode, raw_live, live, mode, source, entry in changes:
        print(('CAPTURE ' if apply else 'PREVIEW ') + entry['file'])
    if not changes:
        print('No changes: ' + component)
        return 0
    if not apply:
        print('Preview only. Add --apply to update the repository. Original configuration stays unchanged.')
        return 0
    for dest, saved, saved_mode, raw_live, live, mode, source, entry in changes:
        if regular(source) != (raw_live, mode) or regular(dest) != (saved, saved_mode):
            raise CaptureError('A source/repository file changed during capture; retry after editing finishes.')
    if manifest_path.read_bytes() != original_manifest:
        raise CaptureError('Manifest changed during capture; retry.')
    manifest.setdefault('captures', {})[component] = {'at': datetime.datetime.now().astimezone().isoformat(), 'source_home': str(home), 'files_changed': len(changes), 'behavior_retested': False}
    new_manifest = (json.dumps(manifest, indent=2) + '\n').encode()
    applied = []
    try:
        for dest, saved, saved_mode, raw_live, live, mode, source, entry in changes:
            atomic_write(dest, live, mode)
            applied.append((dest, saved, saved_mode))
        atomic_write(manifest_path, new_manifest, stat.S_IMODE(manifest_path.stat().st_mode))
    except BaseException:
        for dest, saved, mode in reversed(applied):
            atomic_write(dest, saved, mode)
        if manifest_path.read_bytes() != original_manifest:
            atomic_write(manifest_path, original_manifest, stat.S_IMODE(manifest_path.stat().st_mode))
        raise
    print('Updated', len(changes), 'files and manifest. Review git diff; no commit or push performed.')
    return 0

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('component', choices=COMPONENTS)
    parser.add_argument('--source-home', type=Path, default=Path.home(), help='HOME containing live config; defaults to your HOME')
    parser.add_argument('--apply', action='store_true', help='Write repository copies; without this flag only preview')
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    home = args.source_home.resolve()
    try:
        if args.apply:
            with (root / '.capture.lock').open('a') as lock:
                fcntl.flock(lock, fcntl.LOCK_EX)
                return capture(root, home, args.component, True)
        return capture(root, home, args.component, False)
    except (CaptureError, OSError, ValueError, SyntaxError, configparser.Error) as error:
        print('Capture stopped:', error, file=sys.stderr)
        return 1

if __name__ == '__main__':
    sys.exit(main())
