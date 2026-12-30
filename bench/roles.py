"""Attribute sampled Darwin RSS to process roles for the Blood reports."""
import csv,json,sys
from pathlib import Path

def classify(name):
    s = name.lower()
    if 'chrome' in s or 'chromium' in s: return 'chromium'
    if 'leafmark' in s: return 'leafmark'
    if 'celery' in s: return 'worker'
    if 'granian' in s: return 'web'
    if 'redis-server' in s: return 'broker'
    if 'consumer' in s: return 'consumer'
    if 'pdfto' in s or 'tesseract' in s or 'gs'==s: return 'converter'
    return 'other'

for file in map(Path,sys.argv[1:]):
    with file.with_suffix('.csv').open('w') as out:
        names=['leafmark','web','broker','worker','consumer','converter','chromium','other']
        writer=csv.writer(out)
        writer.writerow(['ns','total_kib']+names)
        for line in file.read_text().splitlines():
            if line.startswith('#'): continue
            t,total,raw=line.split(' ',2)
            processes=json.loads(raw)
            roles=dict.fromkeys(names,0)
            for pid,(ppid,kib,command) in processes.items():
                role=classify(command)
                if role=='other' and ppid in processes: role=classify(processes[ppid][2])
                roles[role]+=kib
            writer.writerow([t,total,*roles.values()])
