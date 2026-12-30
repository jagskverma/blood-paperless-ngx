"""Load only the comparison harness from the pinned PaperRust checkout."""
from pathlib import Path
import importlib.util
base=Path('.lab/paperrust/tools/bench-arm')
spec=importlib.util.spec_from_file_location("prbench",base/'bench.py')
pr=importlib.util.module_from_spec(spec)
spec.loader.exec_module(pr)
def api(name):
    import os
    pr.PORT=18640 if name=='ngx' else 18641
    api=pr.Api()
    api.token=os.environ['LEAF_BENCH_TOKEN'] if name=='leaf' else Path('.lab/auth').read_text().strip().split('Token ')[1].strip('"')
    return api
