import importlib.util,json,tempfile,unittest,hashlib,os
from pathlib import Path
from unittest.mock import patch

SCRIPT=Path(__file__).resolve().parents[1]/'scripts/capture.py'
spec=importlib.util.spec_from_file_location('capture',SCRIPT);capture=importlib.util.module_from_spec(spec);spec.loader.exec_module(capture)

class CaptureTests(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory();self.base=Path(self.temp.name);self.repo=self.base/'repo';self.home=self.base/'home';self.repo.mkdir();self.home.mkdir()
        self.rel='.config/ohmyposh/.mytheme.omp.json';self.dest='terminal/oh-my-posh/home/'+self.rel
        self.original=b'{"palette":{"bg":"#121427"}}\n'
        self.live=self.home/self.rel;self.live.parent.mkdir(parents=True);self.live.write_bytes(self.original)
        self.saved=self.repo/self.dest;self.saved.parent.mkdir(parents=True);self.saved.write_bytes(self.original)
        self.record={'component':'oh-my-posh','target':self.rel,'file':self.dest,'source':str(self.live),'sha256':capture.digest(self.original),'original_sha256':capture.digest(self.original),'mode':0o644}
        (self.repo/'manifest.json').write_text(json.dumps({'files':[self.record]}));self.initial=(self.repo/'manifest.json').read_bytes()
    def tearDown(self):self.temp.cleanup()
    def changed(self):self.live.write_text('{"palette":{"bg":"#202040"}}\n')
    def test_preview_and_apply_manifest_and_source(self):
        self.changed();data=self.live.read_bytes();capture.capture(self.repo,self.home,'oh-my-posh',False)
        self.assertEqual(self.saved.read_bytes(),self.original);self.assertEqual((self.repo/'manifest.json').read_bytes(),self.initial)
        capture.capture(self.repo,self.home,'oh-my-posh',True)
        self.assertEqual(self.saved.read_bytes(),data);self.assertEqual(self.live.read_bytes(),data)
        m=json.loads((self.repo/'manifest.json').read_text());self.assertEqual(m['files'][0]['sha256'],capture.digest(data));self.assertFalse(m['captures']['oh-my-posh']['behavior_retested'])
        stable=(self.repo/'manifest.json').read_bytes();capture.capture(self.repo,self.home,'oh-my-posh',True);self.assertEqual((self.repo/'manifest.json').read_bytes(),stable)
    def test_conflict_does_not_overwrite_user_repo_edits(self):
        self.changed();self.saved.write_text('{"repo":"manual edit"}')
        with self.assertRaises(capture.CaptureError):capture.capture(self.repo,self.home,'oh-my-posh',True)
        self.assertIn('manual edit',self.saved.read_text());self.assertEqual((self.repo/'manifest.json').read_bytes(),self.initial)
    def test_missing_source_aborts_all_preflight(self):
        self.changed();m=json.loads(self.initial);m['files'].append({**self.record,'file':'other.json','target':'missing.json'});(self.repo/'manifest.json').write_text(json.dumps(m))
        with self.assertRaises(capture.CaptureError):capture.capture(self.repo,self.home,'oh-my-posh',True)
        self.assertEqual(self.saved.read_bytes(),self.original)
    def test_mode_change_preserved(self):
        self.live.chmod(0o600);capture.capture(self.repo,self.home,'oh-my-posh',True);self.assertEqual(self.saved.stat().st_mode&0o777,0o600)
    def test_unchanged_binary_asset_is_not_recaptured(self):
        data=b'GIF89a\0legacy image';self.live.write_bytes(data);self.saved.write_bytes(data);self.record['sha256']=capture.digest(data);(self.repo/'manifest.json').write_text(json.dumps({'files':[self.record]}))
        before=(self.repo/'manifest.json').read_bytes();capture.capture(self.repo,self.home,'oh-my-posh',True);self.assertEqual((self.repo/'manifest.json').read_bytes(),before)
        self.live.write_bytes(data+b'changed')
        with self.assertRaises(capture.CaptureError):capture.capture(self.repo,self.home,'oh-my-posh',True)

    def test_secret_or_invalid_data_rejected(self):
        for data in [b'-----BEGIN OPENSSH PRIVATE KEY-----',b'{invalid',b'{"x":"ghp_'+b'A'*35+b'"}',b'\0binary']:
            self.live.write_bytes(data)
            with self.assertRaises(capture.CaptureError):capture.capture(self.repo,self.home,'oh-my-posh',True)
            self.assertEqual(self.saved.read_bytes(),self.original)
    def test_source_and_repo_escape_rejected(self):
        self.live.unlink();outside=self.base/'outside.json';outside.write_bytes(self.original);self.live.symlink_to(outside)
        with self.assertRaises(capture.CaptureError):capture.capture(self.repo,self.home,'oh-my-posh',True)
        self.live.unlink();self.live.write_bytes(self.original);self.saved.unlink();self.saved.symlink_to(outside)
        with self.assertRaises(capture.CaptureError):capture.capture(self.repo,self.home,'oh-my-posh',True)
    def test_path_traversal_rejected(self):
        self.record['target']='../outside';(self.repo/'manifest.json').write_text(json.dumps({'files':[self.record]}))
        with self.assertRaises(capture.CaptureError):capture.capture(self.repo,self.home,'oh-my-posh',True)
    def test_rollback_after_write_failure(self):
        self.changed();original=capture.atomic_write
        def fail_manifest(path,data,mode):
            if path.name=='manifest.json':raise OSError('simulated failure')
            return original(path,data,mode)
        with patch.object(capture,'atomic_write',side_effect=fail_manifest):
            with self.assertRaises(OSError):capture.capture(self.repo,self.home,'oh-my-posh',True)
        self.assertEqual(self.saved.read_bytes(),self.original);self.assertEqual((self.repo/'manifest.json').read_bytes(),self.initial)
    def test_sensitive_pgcli_and_recent_files_blocked(self):
        with self.assertRaises(capture.CaptureError):capture.validate(b'[alias_dsn]\nprod=postgres://user:password@host/db',Path('pgcli/config'))
        with self.assertRaises(capture.CaptureError):capture.validate(b'[text]\nrecentFiles=/private/doc',Path('fp.conf'))
    def test_inshellisense_theme_selection(self):
        self.record.update(component='inshellisense-control',target=None,file='terminal/inshellisense/control/theme.toml');d=self.repo/self.record['file'];d.parent.mkdir(parents=True);d.write_text('useNerdFont=true\n');self.record['sha256']=capture.digest(d.read_bytes())
        s=self.home/'.local/share/inshellisense-themed/theme.toml';s.parent.mkdir(parents=True);s.write_text('useNerdFont=false\n');(self.repo/'manifest.json').write_text(json.dumps({'files':[self.record]}))
        capture.capture(self.repo,self.home,'inshellisense-theme',True);self.assertEqual(d.read_bytes(),s.read_bytes())
    def _setup_featherpad_fixture(self, filename, content):
        rel=f'.var/app/com.github.FeatherPad/config/{filename}'
        dest='apps/featherpad/home/'+rel
        live=self.home/rel;live.parent.mkdir(parents=True,exist_ok=True);live.write_text(content)
        saved=self.repo/dest;saved.parent.mkdir(parents=True,exist_ok=True);saved.write_text(content)
        data=content.encode('utf-8')
        rec={'component':'featherpad','target':rel,'file':dest,'source':str(live),'sha256':capture.digest(data),'original_sha256':capture.digest(data),'mode':0o644}
        manifest_bytes=json.dumps({'files':[rec]}).encode('utf-8')
        (self.repo/'manifest.json').write_bytes(manifest_bytes)
        return live,saved,manifest_bytes
    def test_fp_conf_runtime_only_drift_reports_no_changes(self):
        base='[text]\nrecentFiles=\ntextTabSize=4\n\n[window]\nmax=true\nsize=@Size(1536 893)\n'
        live,saved,initial=self._setup_featherpad_fixture('featherpad/fp.conf',base)
        live.write_text('[text]\nrecentFiles=/tmp/secret.txt, /tmp/other.txt\ntextTabSize=4\n\n[window]\nmax=false\nsize=@Size(767 888)\n')
        self.assertEqual(capture.capture(self.repo,self.home,'featherpad',True),0)
        self.assertEqual(saved.read_text(),base)
        self.assertEqual((self.repo/'manifest.json').read_bytes(),initial)
    def test_fp_conf_real_change_captured_sanitized(self):
        base='[text]\nrecentFiles=\ntextTabSize=4\n\n[window]\nmax=true\nsize=@Size(1536 893)\n'
        live,saved,_=self._setup_featherpad_fixture('featherpad/fp.conf',base)
        live.write_text('[text]\nrecentFiles=/tmp/private.txt\ntextTabSize=2\n\n[window]\nmax=false\nsize=@Size(767 888)\n')
        self.assertEqual(capture.capture(self.repo,self.home,'featherpad',True),0)
        expected='[text]\nrecentFiles=\ntextTabSize=2\n\n[window]\nmax=true\nsize=@Size(1536 893)\n'
        self.assertEqual(saved.read_text(),expected)
        self.assertIn('/tmp/private.txt',live.read_text())
    def test_kdeglobals_strips_kfiledialog_section(self):
        base='[General]\nColorScheme=W3CDesignDark\n\n[Colors:Window]\nBackgroundNormal=18,20,39\n'
        live,saved,initial=self._setup_featherpad_fixture('kdeglobals',base)
        dialog='[KFileDialog Settings]\nShow hidden files=false\nView Style=DetailTree\n\n'
        live.write_text('[General]\nColorScheme=W3CDesignDark\n\n'+dialog+'[Colors:Window]\nBackgroundNormal=18,20,39\n')
        self.assertEqual(capture.capture(self.repo,self.home,'featherpad',True),0)
        self.assertEqual(saved.read_text(),base)
        self.assertEqual((self.repo/'manifest.json').read_bytes(),initial)
        live.write_text('[General]\nColorScheme=W3CDesignLight\n\n'+dialog+'[Colors:Window]\nBackgroundNormal=242,244,248\n')
        self.assertEqual(capture.capture(self.repo,self.home,'featherpad',True),0)
        self.assertEqual(saved.read_text(),'[General]\nColorScheme=W3CDesignLight\n\n[Colors:Window]\nBackgroundNormal=242,244,248\n')
        self.assertNotIn('KFileDialog Settings',saved.read_text())

if __name__=='__main__':unittest.main()
