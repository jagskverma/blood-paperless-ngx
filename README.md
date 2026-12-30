# Leafmark

Leafmark is a single-user PDF archive for macOS. It preserves a byte copy of each original in SQLite. Search a phrase or amount, inspect the matching page and export the original. It runs offline. It has no server, account or external model.

## Build and run

Use macOS with Xcode command-line tools and Blood 0.0.25. Tested on Apple silicon. Run these commands from this directory.

```sh
export BC="$(command -v blood)"
export XDG_CACHE_HOME="$PWD/.lab/cache"
mkdir -p "$XDG_CACHE_HOME"
(cd app && "$BC" build --release -o ../Leafmark)
./Leafmark
```

The default database is `Leafmark.sqlite` in the working directory. Pass another file to open a separate archive. Use a local disk and a dedicated database. Back up the database after closing the app and letting imports finish. Never delete the database to rebuild search. It contains the originals and metadata. Use the rebuild command below to regenerate the disposable full-text index.

1. Drop one PDF or one directory on the window background, or use **Import PDF or folder**. Select a source directory separate from the database. Folder import recurses through ordinary nonhidden files. A child instance performs extraction. **Read scans with OCR** is on by default. Turn it off for digital-only work.
2. Search page text in the top field. Each result identifies the document and page. Select it to see the source and highlighted region. Use the sidebar to filter by title, correspondent, path or an exact tag. **Back** and **Next** below the list move through sets of 100. Page navigation sits under the PDF.
3. Change the title, correspondent or comma-separated tags, then save. Use **Export original** with a new destination. Overwrite is disabled. **Reindex document** reads the archived bytes with the current OCR setting.
4. Open **Import report** for counts and a sample of issues. A page without usable text remains viewable. Reimport an interrupted folder to resume. SHA-256 identifies identical bytes across names and paths. A changed file creates a new entry. Both versions remain available. Deleting a source leaves the archive intact.

### Searching

Phrase and amount searches show the best page from each document first, then the other matching pages. Questions return one page per document. Use the title, source and tag fields to narrow ambiguous results. A normal phrase matches a sequence of words even across line breaks. An amount such as `1,500.00` must match the whole number with those exact separators. A search for `1,500` excludes `1,500,000` and `1,500.00`. Use `pay*` to match word prefixes, or `~venue` for a substring within a word. A substring scan costs more on a large archive.

A question mark or more than eight space-separated words starts a keyword search. Leafmark ranks pages by matching terms and favors documents whose title, correspondent or tags contain those words. It returns sources, without generating an answer. Use double quotes to force a long phrase. Two-character lookups use a literal scan.

Opening a previous Leafmark archive replaces the old trigram index in a transaction. Allow time and free space for the first open. Existing PDF bytes, document IDs and edited metadata stay in place. Reindex an older document to refresh its extracted text. Reimport a previously rejected PDF to try recovery. A recovered PDF uses an in-memory view for search and preview. Export always gives you the original file, including any damage.

### Terminal interface

```sh
./Leafmark demo.sqlite import .lab/set --digital
./Leafmark demo.sqlite search 10037.83
./Leafmark demo.sqlite count maintenance
./Leafmark demo.sqlite edit 1 "March invoice" "Field & Co." "paid, tax"
./Leafmark demo.sqlite search "" Field tax
./Leafmark demo.sqlite export 1 copy.pdf
./Leafmark demo.sqlite index 1
./Leafmark demo.sqlite rebuild
./Leafmark demo.sqlite ui
```

Search prints at most 101 page rows (the UI uses the last row to detect a next page). The internal batch diagnostic looks up one query per line and uses the newest document first. Interactive search and the search command use the same ranked result order. Import reports skipped files individually and returns a summary even when skips occur.

## Capability matrix

| Workflow | Leafmark | Paperless-ngx v3.6.3 |
|---|---|---|
| Ingest | Manual file, folder, drop, CLI | Watched folder, web upload, API, mail |
| Storage | Original BLOB, SHA-256, source paths, WAL | Original media, database, thumbnails, optional archive PDF |
| Duplicate | One original per digest, alternate paths retained | Allows duplicates by default, optional checksum rejection |
| Classification | Editable title, correspondent, tags | Also document types, custom fields, rules, workflows |
| Search | Ranked page and question search, tag and metadata filters | Document-level ranked search, filters, query language |
| Match evidence | Exact digital selection boxes, OCR line boxes and 1-based page | Tested API returned document text and snippet highlights. No structured page hit in this response |
| Scans | Apple Vision English on textless PDF pages | Tesseract and OCRmyPDF, richer configuration |
| Other formats | Reported as unsupported | Images, text and optional additional parsers |
| Recovery | Transaction rollback, retry, per-document re-extraction, limited PDF cross-reference repair, index rebuild | Persistent queue, task records, reprocessing |
| Deployment | One Mac, fixed 1140 × 700 window | Browser, service stack, accounts, permissions, sharing |

### Limits

- PDF only, up to 128 MiB and 50,000 pages per input. Locked, unreadable, empty and unrecoverable inputs are skipped. Hidden paths and symlinks inside folders are ignored. Directory enumeration errors go to stderr. The UI shows the first eight issues. All stored paths reflect the import location.
- Search uses SQLite FTS5 Unicode word indexing. Ranking cannot resolve every repeated name, page or amount. Metadata and literal substring scans use SQLite lowercasing, with limited Unicode support. Highlight positions depend on PDFKit selection ranges or OCR lines. A normalized text match can lack an exact visual highlight.
- The library is local and unencrypted. There is no automatic file watcher, deletion, remote sync, multi-user access, text correction or classification. A process failure may require reopening and reimporting. Changes to different versions are independent. File titles and tags are plain text.
- See [current benchmark and regressions](next/REPORT.md), [earlier real filing failures](real/REPORT.md), [synthetic invoice measurements](BENCHMARK.md), [reproduction](bench/README.md) and [platform choices and licensing](DECISIONS.md).

## Tests

```sh
mkdir -p .lab evidence
(cd bench && "$BC" build --release -o run)
bench/run corpus
bash bench/test.sh
```

The fixture generator writes only under `.lab`. Run tests in a desktop session. The UI test supplies synthetic panel responses and exercises real controls, a child import and the PDF view. The test saves a local screenshot in `evidence/window.png`. Keep screenshots private when they show local file paths. The shell test kills a scratch importer and reopens its archive. It also checks changed content, corruption handling, original byte identity and rebuild. See [Blood output](next/evidence/test.log) and [recovery output](next/evidence/restart.log). The upstream comparison requires additional tools, isolated from this build.

## Reproduce the demo

Follow the [fixture setup](bench/README.md) to create a local demo archive before opening it with `./Leafmark .lab/base.sqlite`. The release excludes PDFs and databases. The [execution audit](next/evidence/audit.txt) records the measured binary and both Blood benchmark drivers.

## Release verification

The public copy passed the six non-UI tests and both scoring tests. The [offline replay](next/replay.sh) reproduced the saved resource and retrieval tables, including the invoice sweep. The [UI run](next/evidence/test.log) is from the original study. The clean rebuild matched the recorded source hashes and all 31 file-backed Mach-O sections of the measured app. The file hash changed with the executable headers and signature.

The public benchmark logs use generic local paths and host names. The timing and memory samples are unchanged.
