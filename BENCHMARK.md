# Leafmark and Paperless-ngx v3.6.3

**Historical run.** See the [new benchmark](next/REPORT.md) for the corrected release. These measurements used the earlier implementation.

**Scope**  These results cover small synthetic invoices. The [real filing comparison](real/REPORT.md) found a stock import failure and reversed the throughput result.

**All 10,000 digital invoices and all 20,000 pages were imported.** An offline join against the manifest verified every extracted amount and byte-for-byte equality of every original in [Leafmark](evidence/bytes-leaf.csv) and [Paperless-ngx](evidence/bytes-up.csv). The native index returned the correct document and physical page for all 10,000 amount queries. The reference API returned highlighted document snippets without structured page numbers.

The timings measure the two workflows on this Mac. Paperless-ngx also performs classification checks, creates thumbnails, tracks tasks and serves authenticated requests. Leafmark is a single-user archive. Treat the results as measurements of these configurations on small digital PDFs. They cannot establish the cost of an equivalent multi-user system.

## Digital workload

| Measurement | Paperless-ngx | Leafmark | Upstream time / Leafmark time |
|---|---:|---:|---:|
| First complete 10,000-file run with selected settings | 1,079.167 s | 6.273 s | 172.03× |
| First run, documents/s | 9.27 | 1,594.09 | 172.03× throughput |
| First 100 additions, after 10,000 | 12.342 s | 0.119 s | 103.77× |
| Startup through known hit, median | 1,270.317 ms | 5.154 ms | 246.48× |
| Query p50, median across trials | 13.120 ms | 3.920 ms | 3.35× |
| Query p95, median across trials | 15.692 ms | 5.250 ms | 2.99× |

Startup in this table is backend/CLI availability through a known hit. The reference includes the broker, workers, web server, database, consumer and readiness probes. Leafmark has no resident backend. Client timings include process startup. The service is already running for the reference query trials. Browser rendering and PDF drawing are outside those query times.

| Trial, 8 warmups then 120 queries | Leafmark startup / p50 / p95 ms | Paperless startup / p50 / p95 ms |
|---|---:|---:|
| [1 native](evidence/leaf1.log) · [1 reference](evidence/up1.log) | 5.001 / 3.834 / 4.578 | 1,409.700 / 12.995 / 15.692 |
| [2 native](evidence/leaf2.log) · [2 reference](evidence/up2.log) | 5.811 / 3.920 / 5.250 | 1,270.317 / 13.120 / 15.758 |
| [3 native](evidence/leaf3.log) · [3 reference](evidence/up3.log) | 5.154 / 4.115 / 5.370 | 1,268.739 / 13.133 / 15.498 |

Each system returned 300 correct single-document hits in 300 positive queries. All 60 negative lookups were empty. Precision and recall on this sample were both 100%. Native page accuracy was 300/300 in these trials. A separate [native batch](evidence/batch.tsv) achieved 10,000/10,000 correct top results with page, p50 0.0686 ms and p95 0.0826 ms. That path keeps SQLite open. It has no paired reference latency. The [Blood report](evidence/summary.txt) uses page=0 as a placeholder when the upstream API has no page field. No reference page accuracy is inferred from the synthetic page footer.

## Resident memory and storage

All values below are KiB. Percentage change is (Leafmark / Paperless − 1) × 100.

| Measurement | Paperless-ngx | Leafmark | Change |
|---|---:|---:|---:|
| Initial ingestion group, median RSS | 1,038,896 | 33,360 | −96.79% |
| Initial ingestion group, peak RSS | 1,402,816 | 33,488 | −97.61% |
| Desktop session, steady, excluding automation | 1,613,408 | 136,976 | −91.51% |
| Desktop session, peak, excluding automation | 1,614,976 | 136,976 | −91.52% |
| Desktop group peak including automation | 1,797,952 | 140,320 | −92.20% |
| Installed allocation | 2,581,536 | 356 | −99.986% |
| Archive growth, including application logs | 245,228 | 40,564 | −83.46% |
| Archive growth, excluding application logs | 209,496 | 40,564 | −80.64% |
| Search index only | 4,732 | 10,708 | **+126.29%** |

The ingestion groups include the small Blood driver and launch helpers. The native importer alone peaked at 28,944 KiB. During the reference bulk run, observed individual peaks were web 278,144, workers 1,016,352, broker 21,712, consumer processes 109,056 and PDF converters 151,904. SQLite is embedded. These peaks occur at different times. [Raw process table](evidence/upstream.csv) and [native table](evidence/tuned.csv).

Steady desktop RSS uses the median of group samples in [10–14 s for Paperless](evidence/browser.csv) and [2–7 s for Leafmark](evidence/ui.csv). Chromium contributed 534,032 KiB at steady state and up to 535,616 KiB. The browser workload signs in from a fresh profile and renders a grid of thumbnails. The native window displays a list and one rendered PDF. There is no separate browser on the native side. The browser controller, shells and other unclassified processes are excluded from the desktop application figures. The full group peak includes them.

The reference stored 160,000 KiB in media including 120,000 KiB of thumbnails, and 86,672 KiB in data including 35,732 KiB of logs. The empty database used 1,444 KiB. The native figure includes the entire new archive. [Database page allocation](evidence/local-check.txt) separates 20,529,152 bytes of original BLOB storage from page text and FTS tables. The combined idx_* tables use more space than the reference index in this trial. They support substring queries at page granularity. Paperless indexes whole documents. Repeated small files, filesystem block allocation and eager thumbnail creation materially affect total storage.


## Optimization and repeated runs

The initial importer forced a FULL-synchronous WAL commit and FTS update on every PDF. [The change](bench/group-commits.patch) groups up to 32 digital inputs or approximately 200 ms of work, checking elapsed time between files. It retains a document savepoint, FULL synchronization and transaction rollback. Scans continue to commit individually. An interrupted digital batch may need up to 32 files reread. The UI records the incomplete path. [The recovery test](evidence/verify.log) stopped the importer after 32 documents were committed, reran the folder, and verified 100 documents, 200 pages and a clean integrity check.

| Digital ingest, seconds | Trial 1 | Trial 2 | Trial 3 | Median |
|---|---:|---:|---:|---:|
| Per file | [8.554](evidence/bulk.log) | [8.791](evidence/old2.log) | [12.652](evidence/old3.log) | 8.791 |
| Grouped | [6.273](evidence/tuned.log) | [6.462](evidence/new2.log) | [6.418](evidence/new3.log) | 6.418 |

The median fell 27.00% (1.370×). The first pair's sampled peak RSS rose from 33,168 to 33,488 KiB (+0.96%). The full reference ingestion ran once. Its elapsed time divided by the native median is **168.15×**, with native throughput of 1,558.17 documents/s. No estimate of full reference run-to-run variance is available. The two later pairs used separate clones of the identical fixture set. An initial symlink staging attempt returned zero documents. The count gate rejected it before timing results were accepted.

| Append 100 new PDFs, seconds | Trial 1 | Trial 2 | Trial 3 | Median |
|---|---:|---:|---:|---:|
| Paperless | [12.342](evidence/delta-up.log) | [12.761](evidence/delta-up2.log) | [12.239](evidence/delta-up3.log) | 12.342 |
| Leafmark | [0.119](evidence/delta-leaf.log) | [0.203](evidence/delta-leaf2.log) | [0.154](evidence/delta-leaf3.log) | 0.154 |

The first append used identical 10,000-document baselines. The two later pairs fed the same additional PDFs to each side, after separate OCR and duplicate checks. The reference then contained 106 extra records (100 accepted copies and six scans). The median ratio was 80.29×. The clock excludes startup but includes submitting the batch and confirming searchable counts. Reference polling has a 200 ms sleep between requests. The harness also checks the last invoice by amount. These times cover incremental indexing of new content. Individual re-extraction and rebuilding were tested for correctness only.

## Duplicate and scan tests

- Leafmark kept the initial count after [100 duplicate copies](evidence/leaf-duplicates.log). [Paperless accepted 100 copies](evidence/up-duplicates.log) under its [v3 default](https://docs.paperless-ngx.com/configuration/#PAPERLESS_CONSUMER_DELETE_DUPLICATES). With its built-in duplicate deletion option enabled on disposable feed copies, [all 100 retries were rejected](evidence/dedup.log). The reference records those as failed tasks with duplicate IDs. The original fixture directory remained unchanged.
- All six [one-page raster amounts](evidence/scans.csv) were recovered exactly by [Apple Vision](evidence/vision.txt) and [OCRmyPDF with Tesseract](evidence/ocr-up.txt). Both used English on textless pages. The reference disabled cleanup, rotation and deskew. See [worker options](evidence/ocr-worker.txt). Vision used different rasterization and recognition. These clean synthetic scans do not test degraded paper, handwriting or mixed pages.
- The native OCR group peaked at 206,976 KiB. The reference group peaked at 1,640,480 KiB. The [native trace](evidence/vision.rss) still shows work at 25.96 s. The [reference trace](evidence/tesseract.rss) ends near 9.45 s, including service startup and shutdown. Native scan processing was slower here. The sample intervals and boundaries differ, so no OCR speedup is claimed.
## What the numbers cover

All runs used the same Apple M5 Mac with 10 CPU cores, 24 GiB RAM and macOS 27.2.1. The [inventory](evidence/inventory.txt) identifies binaries, versions, installed allocation, linked libraries and fixture hashes. The original is the [official v3.6.3 release](https://github.com/paperless-ngx/paperless-ngx/releases/tag/v3.6.3). A dedicated Colima VM failed cloud-init and DNS startup. It was removed. Both measured systems ran natively. VM and container overhead are zero.

The native reference used its unmodified release, Granian over loopback, Redis 8.12.2, the Django SQLite database, Tantivy, a continuous consumer and Celery with five prefork workers. The CLI option recycles workers after 500 tasks. The release default is one. That reduces macOS process-spawn overhead. There was one thread per worker and no periodic scheduler. All services used test-only directories. The reference UI is visible in [the Chromium capture](evidence/reference.png). The local app used one Blood process for CLI ingest, PDFKit, FTS5 and a separate native GUI for desktop tests.

### Inputs and boundaries

- [Blood generator](bench/corpus.blood) produces 10,000 two-page invoices, 15,639,339 logical PDF bytes. One hundred base names repeat in 100 directories. Account and site numbers repeat. Each unique amount appears on one of two alternating pages. A separate 100 additions, 100 exact copies and six scans are outside the initial ingest. The set stresses indexing many small PDFs. It cannot represent complex typesetting or large scans.
- OCR is off in both digital paths. The original consumer gets staged copies because it removes inputs. Its ingestion clock starts at the one-shot consumer command on a ready stack and ends at the first successful authenticated API poll for all 10,000 documents containing “maintenance”. Polls follow queue submission and run about every two seconds. [Raw polls](evidence/up.log) place the last transition between 1,077.063 and 1,079.167 seconds. Queue submission took 182.391 seconds and overlapped workers. [Database checks](evidence/reference-check.txt) found 10,000 successful tasks, two pages per record and unique references. [The independent byte check](evidence/bytes-up.csv) verified every original and extracted amount.
- Leafmark's clock includes process launch, schema creation, import, closing, reopening and a distinct-document count through the index. The reference creates thumbnails and task histories and runs network services. Leafmark renders on demand. Reported ratios describe these end-to-end configurations. They do not isolate language performance. Service provisioning, fixture generation and staging are excluded.
- Query times include a fresh client launch for each lookup. A curl process requests the token-authenticated documents API. A Leafmark process opens the local database and prints tabular matches. These are different front ends and payloads. Startup includes starting the stack and probing one known amount. Native CLI startup includes opening the database and the first lookup. The browser and GUI run separately. Query trials alternate on the same inputs. Timings use a monotonic clock. Percentiles use nearest rank. The body of each reference hit must contain the invoice identifier. The local result must contain the correct directory, base name and, for page credit, physical page.
- The process sampler acquires the shared advisory lock before each measurement or consecutive series. Other local work can still affect timings. In particular the initial long reference run overlapped some builds, correctness checks and a separate browser smoke check. The [raw RSS](evidence/upstream.rss) includes timestamps, process IDs and separate resident sizes. RSS sums can double-count shared pages and miss short-lived helpers between samples. The reference bulk sample interval was 0.5 seconds plus ps overhead. System-wide services, file cache and GPU allocations outside the process group are excluded. These are sampled peaks.
- Disk is allocated KiB from du, rounded by the filesystem. The installed reference includes the unpacked release, frozen Python environment and native tools. It excludes the downloaded archives, caches, system Python, Chromium driver, OS libraries and compilers. The local installed size is the single release executable. Growth includes media, search structures and the database. Upstream growth also includes application logs and thumbnails. Test harness redirects outside data and media are excluded. Full stack files, indexes and original bytes are separate measures.
