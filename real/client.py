"""Use PaperRust's actual Api and continuous-load routine on both local transports."""
import http.client,json,random,sys,time,urllib.parse
from pathlib import Path
from dependency import api,pr

class Connection(http.client.HTTPConnection):
    def getresponse(self):
        r=super().getresponse()
        self.pages=r.getheader('X-Pages','')
        return r

def path(q):
    return '/api/documents/?query='+urllib.parse.quote(q,safe='')+'&page_size=5&fields=id'

def fetch(client,conn,q):
    start=time.perf_counter_ns()
    status,data=client.req('GET',path(q),conn=conn)
    elapsed=time.perf_counter_ns()-start
    if status!=200:
        return elapsed,status,[],[]
    hits=json.loads(data)['results']
    return elapsed,status,[int(r['id']) for r in hits],conn.pages.split(',') if conn.pages else []

def run(group,name):
    client=api(name)
    conn=Connection('127.0.0.1',pr.PORT,timeout=90)
    queries=[]
    if group=='finance':
        for line in Path('.lab/probes.tsv').read_text().splitlines():
            kind,_,_,_,text=line.split('\t')
            queries.append(text if kind=='question' else '"'+text+'"')
        warm=['electric','revenue','expense','revenue growth','operations','investments','inventory','finance','stock','acquisition']
    else:
        queries=pr.WORDS
        warm=pr.WORDS[::2]
    for word in warm:
        _,status,_,_=fetch(client,conn,word)
        if status!=200: raise RuntimeError(f'HTTP {status} during warmup')
    conn.close()
    if group=='s4':
        with open('evidence/s4-'+name+'-load.jsonl','w') as log:
            for rep in (1,2,3):
                for term in ('rechnung','zwetschgenröster'):
                    target=[path(term)]
                    pr.run_load(client,target,10,1)
                    record=pr.run_load(client,target,50,1)
                    print(json.dumps(dict(term=term,rep=rep,**record)),file=log,flush=True)
    print('READY',flush=True)
    for rep in (1,2,3):
        if not Path('.lab/go-'+name+'-'+str(rep)).exists():
            for _ in range(12000):
                if Path('.lab/go-'+name+'-'+str(rep)).exists():break
                time.sleep(.05)
            else:raise TimeoutError('turn not received')
        conn.close()
        indexes=list(range(len(queries)))
        random.Random(8471+rep).shuffle(indexes)
        with open(f'evidence/{group}-{name}-{rep}.tsv','w') as log:
            for i in indexes:
                elapsed,status,ids,pages=fetch(client,conn,queries[i])
                print(i,elapsed,status,','.join(map(str,ids)) or '-',','.join(map(str,pages)) or '-',sep='\t',file=log)
        Path(f'.lab/done-{name}-{rep}').touch()
    conn.close()

if __name__=='__main__':run(*sys.argv[1:])
