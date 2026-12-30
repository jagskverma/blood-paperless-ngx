import json,signal,sys,time
from dependency import pr,api
from pathlib import Path
name=sys.argv[1]
rec=pr.Recorder()
p=pr.Probe(api(name),rec,"s4_during")
signal.signal(signal.SIGTERM,lambda *a:p.stop.set())
p.start()
p.join()
Path('evidence/s4-'+name+'-during.json').write_text(json.dumps(rec.recs,indent=1))
