"""Development diagnostic, restricted to labeled targets. Never used by Leafmark.

For each heuristic show [top one, top five, cited page] on the 84 and 363
archives. The exploratory exact score permits a partial hit with a low score.
The final product rejects partial amounts. See driver/report.blood for the
authoritative scoring of actual result IDs after all changes.
"""
import sqlite3, collections, re

def test(file):
    db = sqlite3.connect('file:.lab/' + file + '.sqlite?mode=ro', uri=True)
    for kind in ['phrase', 'number']:
        res = collections.defaultdict(lambda: [0, 0, 0])
        for ln in open('.lab/probes.tsv'):
            typ, _, gold, pg, q = ln.rstrip('\n').split('\t')
            if typ != kind:
                continue
            q = q.lower()
            query = '"' + q + '"'
            if ' ' in q and q.endswith('s'):
                query += ' OR "' + q[:-1] + ' s"'
            hits = collections.defaultdict(list)
            for k, title, body, rank, num, count in db.execute('select p.id,d.title,p.body,-rank,p.num,d.count from idx join page p on p.rowid=idx.rowid join doc d using(id) where idx match ?', (query,)):
                body = body.lower()
                if typ == 'number' and q not in body:
                    continue
                tf = max(1, body.count(q))
                exact = len(re.findall('(?<!\\d[,.])(?<!\\d)' + re.escape(q) + '(?!\\d|[.,]\\d)', body)) if kind == 'number' else tf
                currency = min(8, sum((body.count(k) for k in '$€£¥')))
                hits[k, title[:-4], count].append((rank, num, tf, currency, len(body), body.count(','), exact))
            scores = collections.defaultdict(dict)
            for key, rows in hits.items():
                n = key[2]
                m = max((r[0] for r in rows))
                s = sum((r[0] for r in rows))
                t = sum((r[2] for r in rows))
                u = sum((r[6] for r in rows))
                for factor in (0, 0.1, 0.25, 0.5, 1, 2):
                    for nm, calculate in [('tf', lambda r: r[2]), ('monetary', lambda r: r[0] * (1 + 0.08 * r[3])), ('bm', lambda r: r[0]), ('table', lambda r: r[0] * (1 + 0.012 * min(r[5], 70))), ('exact', lambda r: r[6] + 0.05 * r[0]), ('dollar', lambda r: r[2] * (1 + 0.08 * r[3]))]:
                        ar = [(calculate(r), -r[1]) for r in rows]
                        best, page = max(ar)
                        for weight, val in [('sum', sum((a for a, b in ar))), ('peak', best * (1 + 0.07 * min(len(rows) - 1, 8))), ('mix', best + 0.3 * sum((a for a, b in ar)))]:
                            scores[nm, weight, factor][key] = (val / (1 + n / 100 * factor), -page)
            for scheme, v in scores.items():
                ranking = sorted(v, key=lambda z: (v[z][0], z[0]), reverse=True)
                rk = next((i + 1 for i, z in enumerate(ranking) if z[1] == gold), 10000)
                hit = next((v[z][1] == int(pg) for z in ranking[:5] if z[1] == gold), False)
                a = res[scheme]
                a[0] += int(rk == 1)
                a[1] += int(rk <= 5)
                a[2] += int(hit)
        yield res
for kind, l, r in zip(('phrase', 'number'), test('repeat3/.lab/finance'), test('finance')):
    print(kind)
    names = sorted(l, key=lambda k: sum((a * b for a, b in zip([0.2, 1, 0.25], [a + b for a, b in zip(l[k], r[k])]))), reverse=True)
    for k in [k for k in names if k[0] in ('bm', 'monetary', 'exact')]:
        print(k, l[k], r[k])
    print('others')
    for k in [('bm', 'sum', 0), ('monetary', 'peak', 0), ('tf', 'sum', 0.5), ('exact', 'sum', 0.25), ('table', 'peak', 0)]:
        print(k, l[k], r[k])
