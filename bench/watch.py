"""Darwin process-group sampling and advisory lock. No archive access."""
import fcntl, os, subprocess, sys, time, json
from pathlib import Path
name = sys.argv[1]
# In a multi-stage measurement, pass the same open file description to child samplers.
path='/tmp/blood-apps-comparison.lock'
fd=os.environ.get('LEAF_LOCK_FD')
with (os.fdopen(os.dup(int(fd)),'a') if fd else open(path,'a')) as lock:
    assert os.path.samestat(os.fstat(lock.fileno()),os.stat(path))
    fcntl.flock(lock, fcntl.LOCK_EX)
    if name=='series':
        os.set_inheritable(lock.fileno(),True)
        os.environ['LEAF_LOCK_FD']=str(lock.fileno())
        os.execvp(sys.argv[2],sys.argv[2:])
    with open('evidence/'+name+'.rss','w',buffering=1) as out:
        print('#', time.ctime(), os.getloadavg(),sys.argv[2:], file=out)
        t = time.monotonic_ns()
        p = subprocess.Popen(sys.argv[2:],start_new_session=True)
        while p.poll() is None:
            rows = subprocess.check_output(['ps','-axo','pgid=,pid=,ppid=,rss=,comm='],text=True)
            group = {}
            tree = {}
            for line in rows.splitlines():
                g, pid, parent, rss, exe = line.split(None,4)
                tree[pid]=[parent,int(rss),os.path.basename(exe)[:96]]
                if int(g)==p.pid:
                    group[pid]=tree[pid]
            # Chromium gives some helpers their own process group.
            while True:
                added={k:v for k,v in tree.items() if k not in group and v[0] in group}
                if not added: break
                group.update(added)
            print(time.monotonic_ns()-t,sum(item[1] for item in group.values()),json.dumps(group,separators=(',',':')),file=out)
            time.sleep(float(os.getenv('INTERVAL','.5')))
        sys.exit(p.returncode)
