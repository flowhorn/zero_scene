"""Materialize the experimental scene3d changes without editing upstream."""
import hashlib
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
UPSTREAM = Path('third_party/flutter_scene')
PACKAGE = Path('packages/scene3d')
PATCH = ROOT / 'patches/scene3d.patch'


def git(*args, cwd=ROOT):
    return subprocess.check_output(['git', *args], cwd=cwd).decode().strip()


def main():
    revision = git('ls-files', '--stage', UPSTREAM).split()[1]
    git('submodule', 'update', '--init', '--depth', '1', '--', UPSTREAM)
    upstream = ROOT / UPSTREAM
    if git('rev-parse', 'HEAD', cwd=upstream) != revision:
        raise SystemExit(f'Expected flutter_scene at {revision}')
    output = ROOT / PACKAGE
    marker = output / '.zero_scene'
    stamp = revision + '\n' + hashlib.sha256(PATCH.read_bytes()).hexdigest() + '\n'
    if output.exists():
        if not marker.is_file() or marker.read_text() != stamp:
            raise SystemExit(f'Move {output} aside and rerun bootstrap to refresh it.')
        print(f'{PACKAGE} already prepared from {revision}')
        return
    with tempfile.TemporaryDirectory() as tmp:
        archive = subprocess.check_output(
            ['git', 'archive', '--format=tar', revision, PACKAGE], cwd=upstream)
        subprocess.run(['tar', '-xf', '-'], input=archive, cwd=tmp, check=True)
        git('apply', '--whitespace=error', PATCH, cwd=tmp)
        shutil.move(Path(tmp) / PACKAGE, output)
        marker.write_text(stamp)
    print(f'Prepared {PACKAGE} from flutter_scene {revision}')


if __name__ == '__main__':
    main()
