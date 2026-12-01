"""Project-local, code-only Graphify runner; never a production dependency."""
from pathlib import Path
import argparse
import json
import os
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
VERSION = '0.9.124'
ENV = ROOT / '.tools' / 'graphify'
BIN = ENV / ('Scripts/graphify.exe' if os.name == 'nt' else 'bin/graphify')

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action', choices=['install', 'build', 'query', 'explain', 'path'])
    parser.add_argument('terms', nargs='*')
    args = parser.parse_args()
    if args.action == 'install':
        if BIN.exists():
            current = subprocess.check_output([str(BIN), '--version'], text=True).strip()
            if current == 'graphify ' + VERSION:
                print(current + ' already installed locally.')
                return
            parser.error('Existing local Graphify version differs; update deliberately.')
        import shutil
        uv = shutil.which('uv')
        if uv:
            subprocess.run([uv, 'venv', str(ENV)], check=True)
            subprocess.run([uv, 'pip', 'install', '--python', str(ENV / ('Scripts/python.exe' if os.name == 'nt' else 'bin/python')), '-r', str(Path(__file__).with_name('requirements.txt'))], check=True)
        else:
            subprocess.run([sys.executable, '-m', 'venv', str(ENV)], check=True)
            python = ENV / ('Scripts/python.exe' if os.name == 'nt' else 'bin/python')
            subprocess.run([str(python), '-m', 'pip', 'install', '-r', str(Path(__file__).with_name('requirements.txt'))], check=True)
        return
    if not BIN.exists():
        parser.error('Run python tools/graphify/run.py install first.')
    version = subprocess.check_output([str(BIN), '--version'], text=True).strip()
    if version != 'graphify ' + VERSION:
        parser.error('Unexpected Graphify version: ' + version)
    if args.action == 'build':
        subprocess.run([str(BIN), 'extract', '.', '--code-only', '--max-workers', '2'], cwd=ROOT, check=True)
        subprocess.run([str(BIN), 'cluster-only', '.'], cwd=ROOT, check=True)
        graph = json.loads((ROOT / 'graphify-out/graph.json').read_text())
        assert graph['graph']['graphify_version'] == VERSION
        sources = {n.get('source_file', '') for n in graph['nodes']}
        forbidden = ('storage/', '.tools/', 'data/', 'clients/flutter/assets/data/')
        if any(s.startswith(forbidden) or s.endswith(('config.local.php', '.jks', '.keystore')) for s in sources):
            raise RuntimeError('Excluded private/generated path appeared in graph')
        print(f"Validated {len(graph['nodes'])} nodes / {len(graph['links'])} edges; local code-only extraction.")
    else:
        subprocess.run([str(BIN), args.action, *args.terms], cwd=ROOT, check=True)

if __name__ == '__main__':
    main()
