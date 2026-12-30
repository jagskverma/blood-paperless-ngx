"""Read pages with a third PDF engine. No access to either measured database or search results."""
import importlib.metadata, json, hashlib
from pathlib import Path
import pypdfium2 as pdfium
src=Path('.lab/financebench')
known={line.strip() for line in Path('.lab/targets').read_text().splitlines()}
manifest={fn.split('/')[-1]:digest for digest,fn in (r.split('  ',1) for r in Path('evidence/filings.sha256').read_text().splitlines())}
seen={manifest[f] for f in known}
assert len(seen)==84
exclude=[]
record=[]
with open('.lab/blind-pages.tsv','w') as out:
    for fn,digest in sorted(manifest.items()):
        if digest in seen:continue
        seen.add(digest)
        f=src/'pdfs'/fn
        assert hashlib.sha256(f.read_bytes()).hexdigest()==digest
        try:
            doc=pdfium.PdfDocument(f)
        except pdfium.PdfiumError as exc:
            exclude.append((fn,str(exc)))
            continue
        # Fixed hash order. Neither answer annotations nor archive output affect sampling.
        sample=sorted(range(len(doc)),key=lambda i:hashlib.sha256(f'{digest}/{i}'.encode()).digest())[:8]
        pages=[]
        for i in sample:
            page=doc[i]
            layer=page.get_textpage()
            s=layer.get_text_bounded()
            line=' | '.join(' '.join(row.split()) for row in s.replace(chr(0),' ').splitlines())
            if line:
                pages.append(i+1)
                print(digest[:16],f.stem,i+1,line,sep='\t',file=out)
            layer.close()
            page.close()
        doc.close()
        record.append((fn,pages))
assert len(seen)==363
Path('evidence/blind/sampling.json').write_text(json.dumps(dict(engine=importlib.metadata.version('pypdfium2'),excluded=exclude,files=record),indent=1)+'\n')
print(len(record),'readable files',len(exclude),'excluded by PDFium')
