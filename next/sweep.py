"""Transport only. Send Blood-generated literal amount probes to each API."""
import random
from pathlib import Path
from client import api, Connection, pr, fetch

terms = [row.split('\t')[1] for row in Path('evidence/cases.tsv').read_text().splitlines()]
assert len(terms) == 13000 and len(set(terms)) == 13000
indices = list(range(len(terms)))
random.Random(458).shuffle(indices)
clients = {}
for engine in ('leaf', 'ngx'):
    adapter = api(engine)
    conn = Connection('127.0.0.1', pr.PORT, timeout=90)
    for index in indices[:10]:
        assert fetch(adapter, conn, terms[index])[1] == 200
    clients[engine] = adapter, conn, open(f'evidence/sweep-{engine}.tsv', 'w')

for start in range(0,len(indices),100):
    order = ('leaf','ngx') if start % 200 == 0 else ('ngx','leaf')
    for engine in order:
        adapter, conn, log = clients[engine]
        for index in indices[start:start+100]:
            elapsed, status, ids, pages = fetch(adapter, conn, terms[index])
            print(index, elapsed, status, ','.join(map(str,ids)) or '-',
                  ','.join(pages) or '-', sep='\t', file=log)
        log.flush()
    if start % 1000 == 900:
        print(start+100, flush=True)
for adapter, conn, log in clients.values():
    conn.close()
    log.close()
