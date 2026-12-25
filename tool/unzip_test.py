import importlib.util
import os
import shutil
import subprocess
from pathlib import Path
import tempfile
import unittest
import zipfile

spec = importlib.util.spec_from_file_location('fallback', Path(__file__).with_name('unzip.py'))
fallback = importlib.util.module_from_spec(spec)
spec.loader.exec_module(fallback)


class BootstrapZipTests(unittest.TestCase):
    def test_flutter_flags_and_executable_permissions(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            archive = root / 'sdk.zip'
            entry = zipfile.ZipInfo('dart-sdk/bin/dart')
            entry.external_attr = 0o100755 << 16
            with zipfile.ZipFile(archive, 'w') as bundle:
                bundle.writestr(entry, 'fixture')
            fallback.extract(['-o', '-q', str(archive), '-d', str(root / 'out')])
            result = root / 'out/dart-sdk/bin/dart'
            self.assertEqual(result.read_text(), 'fixture')
            self.assertEqual(result.stat().st_mode & 0o777, 0o755)

    def test_rejects_path_traversal(self):
        with tempfile.TemporaryDirectory() as directory:
            archive = Path(directory) / 'bad.zip'
            with zipfile.ZipFile(archive, 'w') as bundle:
                bundle.writestr('../outside', 'bad')
            with self.assertRaises(ValueError):
                fallback.extract([str(archive), '-d', str(Path(directory) / 'out')])


    def test_flutter_find_permission_normalization(self):
        spec = importlib.util.spec_from_file_location('find_fallback', Path(__file__).with_name('find.py'))
        helper = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(helper)
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            nested = root / 'bin'
            nested.mkdir(mode=0o700)
            binary = nested / 'dart'
            binary.write_text('fixture')
            binary.chmod(0o700)
            data = nested / 'data'
            data.write_text('fixture')
            data.chmod(0o600)
            helper.normalize([str(root), '-type', 'd', '-exec', 'chmod', '755', '{}', ';'])
            helper.normalize([str(root), '-type', 'f', '-perm', '/u+x', '-exec', 'chmod', 'a+x,a+r', '{}', ';'])
            self.assertEqual(nested.stat().st_mode & 0o777, 0o755)
            self.assertEqual(binary.stat().st_mode & 0o777, 0o755)
            self.assertEqual(data.stat().st_mode & 0o777, 0o600)
            with self.assertRaises(ValueError):
                helper.normalize([str(root), '-delete'])



    def test_minimal_host_path_without_unzip_find_or_which(self):
        # Exercise the actual preflight and all three generated executables, no Flutter or network.
        source = Path(__file__).resolve().parent
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'tool').mkdir()
            for name in ['ensure-unzip.sh', 'unzip.py', 'find.py', 'which.py']:
                shutil.copyfile(source / name, root / 'tool' / name)
            binaries = root / 'bin'
            binaries.mkdir()
            required = 'python3 bash git curl mkdir cp chmod rm mv uname dirname basename readlink sed grep head tail tr cat touch sleep'.split()
            for name in required:
                executable = shutil.which(name)
                self.assertIsNotNone(executable, name)
                (binaries / name).symlink_to(executable)
            archive = root / 'fixture.zip'
            entry = zipfile.ZipInfo('sdk/bin/dart')
            entry.external_attr = 0o100700 << 16
            with zipfile.ZipFile(archive, 'w') as bundle:
                bundle.writestr(entry, 'fixture')
            command = r"""set -euo pipefail
source tool/ensure-unzip.sh
which -a python3
if which definitely_missing_test_binary; then exit 1; fi
unzip -o -q fixture.zip -d extracted
find extracted -type d -exec chmod 755 {} \;
find extracted -type f -perm /u+x -exec chmod a+x,a+r {} \;
"""
            completed = subprocess.run([str(binaries / 'bash'), '-c', command], cwd=root,
                env={**os.environ, 'PATH': str(binaries)}, capture_output=True, text=True)
            self.assertEqual(completed.returncode, 0, completed.stdout + completed.stderr)
            self.assertIn('executable discovery', completed.stdout)
            self.assertEqual((root / 'extracted/sdk/bin/dart').stat().st_mode & 0o777, 0o755)


if __name__ == '__main__':
    unittest.main()
