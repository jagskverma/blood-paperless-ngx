import sqlite3,collections
db=sqlite3.connect("file:.lab/pipeline.sqlite?mode=ro",uri=True)
for kind in ['number','phrase']:
 t=collections.Counter()
 for ln in open('.lab/probes.tsv'):
    typ,_,gold,pg,q=ln.rstrip('\n').split('\t')
    if typ!=kind:continue
    q=q.lower()
    hits=collections.defaultdict(list)
    for k,title,body,rank,num in db.execute("select p.id,d.title,p.body,-rank,p.num from idx join page p on p.rowid=idx.rowid join doc d using(id) where idx match ?",('"'+q+'"',)):
        hits[(k,title[:-4])].append((rank,num,body.lower().count(q),body.count(','),len(body),body.count('$')))
    for literal in (False,True):
        docs={key:[r for r in v if not literal or r[2]] for key,v in hits.items()}
        scores=collections.defaultdict(dict)
        for key,rows in docs.items():
            if not rows: continue
            m=max(r[0] for r in rows);s=sum(r[0] for r in rows);n=len(rows)
            val={'peak':m,'balanced':m*(1+.07*min(n-1,8)),'sum':s,'capped':m*(1+.25*min(n-1,5)),'cash':max(r[0]*(1+.08*min(r[5],8))for r in rows)*(1+.07*min(n-1,8)),'table':max(r[0]*(1+.012*min(r[3],70))for r in rows)*(1+.07*min(n-1,8)),'combined':m+s*.3,'raw':sum(r[2] for r in rows)+.1*m,'concise':max(r[2]/(r[4]+2000) for r in rows)}
            for k,v in val.items():scores[k][key]=v
        for k,v in scores.items():
            names=[key[1] for key in sorted(v,key=lambda z:(v[z],z[0]),reverse=True)]
            t[(literal,k,1)]+=names[0]==gold
            t[(literal,k,5)]+=gold in names[:5]
 for (l,k,n),v in t.items():
    if n==5 and (kind=='number' or not l): print(kind,l,k,t[l,k,1],v)
