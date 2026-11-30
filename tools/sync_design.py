import json
from pathlib import Path
r=Path(__file__).resolve().parents[1]
t=json.loads((r/'design/tokens.json').read_text())
css='/* Generated from design/tokens.json */\n:root{'+''.join(f'--{k}:{v};' for k,v in t['colors'].items())+'}\n'
(r/'preview/src/tokens.css').write_text(css)
