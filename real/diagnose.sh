#!/bin/bash
set -eu
clang -framework PDFKit -framework Foundation inspect.m -o .lab/inspect
.lab/inspect .lab/financebench/pdfs/BESTBUY_2023_8K_dated-2023-04-12.pdf >evidence/pdfkit.log
{
    for file in .lab/financebench/pdfs/INTEL_2023_8K_dated-2023-{02-10,08-16}.pdf; do
        file "$file"
        .lab/tools/bin/pdfinfo "$file" 2>&1 || true
    done
} >evidence/damaged.log
sqlite3 -readonly .lab/failed.sqlite 'select count(*) from doc; select root from pending;' >evidence/stock-count.log
grep -E 'Invalid PDF|CoreGraphics|Duplicates' .lab/finance-leaf.log >evidence/rejections.log
