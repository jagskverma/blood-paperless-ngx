"""Apply PaperRust's published scan metric directly to both sets of extracted text."""
import json,sqlite3,sys,statistics
from pathlib import Path
from dependency import pr
folder=sys.argv[1]
manifest=json.loads(Path('.lab/pr/scan_manifest.json').read_text())
sql=[
    ('leaf','.lab/s4.sqlite','SELECT path,body FROM doc JOIN page USING(id) WHERE num=1'),
    ('ngx',folder+'/data/db.sqlite3','SELECT original_filename,content FROM documents_document')]
for name,file,stmt in sql:
    con=sqlite3.connect('file:'+file+('?mode=ro' if Path(file+'-wal').exists() else '?immutable=1'),uri=True)
    docs={Path(f).name:body for f,body in con.execute(stmt)}
    scores={fn:pr.word_recall(meta['text'],docs.get(fn,'')) for fn,meta in manifest.items()}
    out=dict(n=len(scores),missing=len(set(manifest)-docs.keys()),median=statistics.median(scores.values()),
             minimum=min(scores.values()),per_doc=scores)
    print(name,len(docs),out['median'],out['minimum'],out['missing'])
    Path('evidence/s4-'+name+'-ocr.json').write_text(json.dumps(out,indent=1)+'\n')
    con.close()
Path('evidence/s4-terms.txt').write_text('\n'.join(pr.WORDS)+'\n')
for name in ('leaf','ngx'):
    rows=json.loads(Path('evidence/s4-'+name+'-during.json').read_text())
    metrics=pr.summarize_recs(rows,'s4_during')
    Path('evidence/s4-'+name+'-probe.json').write_text(json.dumps(metrics,indent=1)+'\n')
    load=[json.loads(r) for r in Path('evidence/s4-'+name+'-load.jsonl').read_text().splitlines()]
    for term in ['rechnung','zwetschgenröster']:
        values=[row for row in load if row['term']==term]
        print(name,term,{k:statistics.median(r[k] for r in values) for k in ['median_ms','p95_ms','rps']},sum(r['errors'] for r in values))
    ids={int(f[0]):f[-1] for f in (line.split('\t') for line in Path('evidence/s4-'+name+'-index.tsv').read_text().splitlines())}
    for rep in range(1,4):
        rows=[line.split('\t') for line in Path(f'evidence/s4-{name}-{rep}.tsv').read_text().splitlines()]
        assert sorted(int(r[0]) for r in rows)==list(range(len(pr.WORDS)))
        rare=next(r for r in rows if pr.WORDS[int(r[0])]=='zwetschgenröster')
        print(name,rep,'errors',sum(r[2]!='200' for r in rows),'no hits',sum(r[3]=='-' for r in rows),
            'rare files',sorted(ids[int(k)] for k in rare[3].split(',') if k!='-'))
