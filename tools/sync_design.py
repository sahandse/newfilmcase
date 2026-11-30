"""Keep CSS and Flutter color constants in sync with design/tokens.json."""
import argparse,json,re
from pathlib import Path
r=Path(__file__).resolve().parents[1]
t=json.loads((r/'design/tokens.json').read_text())
css='/* Generated from design/tokens.json */\n:root{'+''.join(f'--{k}:{v};' for k,v in t['colors'].items())+'}\n'
theme=(r/'lib/theme.dart').read_text()
for key,value in t['colors'].items():
    theme=re.sub(rf'(static const {key} = Color\()0x[0-9A-Fa-f]{{8}}',rf'\g<1>0xFF{value[1:]}',theme)
outputs={r/'preview/src/tokens.css':css,r/'lib/theme.dart':theme}
parser=argparse.ArgumentParser();parser.add_argument('--check',action='store_true');args=parser.parse_args()
changed=[str(p.relative_to(r)) for p,value in outputs.items() if p.read_text()!=value]
if args.check:
    if changed:raise SystemExit('Design tokens are out of sync: '+', '.join(changed))
    print('CSS and Flutter design colors match design/tokens.json')
else:
    for p,value in outputs.items():p.write_text(value)
