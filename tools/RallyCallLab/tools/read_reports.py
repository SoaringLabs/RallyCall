"""Extract Lab 0.2 and 0.3 SavedVariables as data, without executing any Lua."""
import csv
import json
import re
import sys
from pathlib import Path
from collections import Counter

def collect(path):
    seen = set()
    for raw in Path(path).read_text(encoding='utf-8-sig').splitlines():
        if '"' not in raw:
            continue
        raw = raw.split('=', 1)[1] if raw.lstrip().startswith('["report"]') else raw
        quoted = re.search(r'"(?:[^"\\]|\\.)*"',raw)
        if not quoted:
            continue
        data = json.loads(quoted.group())
        if re.search(r'RallyCallLab 0\.[23]\.0 ',data) and data not in seen:
            seen.add(data)
            yield data

def rows(data):
    if '模式 性能观测' in data or '模式 性能快照' in data:
        return
    face = None
    for line in data.splitlines():
        if line.startswith('['):
            face,scale,effective=line[1:-1].rsplit(None,2)
        elif face:
            name,status,*detail=line.split()
            fields=dict(d.split('=',1) for d in detail if '=' in d)
            yield (face,scale,effective.split('=')[1],name,status,
                   *(fields.get(k,'') for k in ['naturalW','drawnH','box','font','truncated']))

def export(src,dest):
    dest.mkdir(exist_ok=True, parents=True)
    for i,data in enumerate(collect(src)):
        if '模式 真实布局' in data:
            mode = 'layout'
        elif '模式 极限压力' in data:
            mode = 'stress'
        elif '模式 性能观测' in data or '模式 性能快照' in data:
            mode = 'perf'
        else:
            mode = 'capture'
        prefix=dest/f'{mode}-{i:02d}'
        prefix.with_suffix('.txt').write_text(data+'\n')
        samples=list(rows(data))
        print(prefix.name, ' / '.join(data.splitlines()[:6])[:310])
        if samples:
            if data.startswith('样本完成'):
                assert len(samples)==len(set(r[:2]+r[3:4] for r in samples))==240
            with prefix.with_suffix('.csv').open('w',encoding='utf-8-sig',newline='') as f:
                writer=csv.writer(f)
                writer.writerow('face scale effective sample result naturalW drawnH box font truncated'.split())
                writer.writerows(samples)
            print(Counter((r[0],r[4]) for r in samples))
            print(Counter((r[0],r[3]) for r in samples if r[4]=='overflow'))
if __name__=='__main__':
    export(sys.argv[1],Path(sys.argv[2]))
