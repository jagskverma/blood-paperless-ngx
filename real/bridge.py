"""Read-only transport for the stock Leafmark CLI. Never writes a document."""
import json, os, subprocess, sys
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import urlsplit,parse_qs

class Local(BaseHTTPRequestHandler):
    protocol_version="HTTP/1.1"
    disable_nagle_algorithm=True
    def do_GET(self):
        uri=urlsplit(self.path)
        if uri.path!='/api/documents/' or self.headers.get("Authorization")!="Token "+os.environ["LEAF_BENCH_TOKEN"]:
            return self.send_error(403)
        args=parse_qs(uri.query)
        term=args.get("query",[""])[0]
        if term.startswith('"') and term.endswith('"'):
            term=term[1:-1]
        lines=subprocess.check_output([os.environ.get("ARCHIVE_BIN","../Leafmark"),sys.argv[1],"search",term],text=True,timeout=120).splitlines()
        hits={}
        for line in lines:
            doc,page,*_=line.split("\t")
            hits.setdefault(int(doc),int(page))
        ids=list(hits)[:int(args['page_size'][0])]
        body=json.dumps(dict(count=len(hits),results=[dict(id=d) for d in ids]),separators=(',',':')).encode()
        self.send_response(200)
        self.send_header('Content-Type','application/json')
        self.send_header('Content-Length',str(len(body)))
        self.send_header('X-Pages',','.join(str(hits[d]) for d in ids))
        self.end_headers()
        self.wfile.write(body)
    def log_message(self,*args): pass

HTTPServer(('127.0.0.1',18641),Local).serve_forever()
