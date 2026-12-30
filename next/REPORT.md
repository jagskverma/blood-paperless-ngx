# Leafmark and Paperless-ngx 3.6.3 on the same documents

Leafmark imported **363 of 363 distinct real PDFs**, preserved all 702,345,582 original bytes and recognized five duplicates. The first completed search took **45.39 s** from submission, against **107.69 s** on Paperless-ngx. On the smaller set repeated three times, the median speedup was **1.85×**. The old Leafmark stopped partway through import.

[How to reproduce](README.md) · [Product and scope](../README.md) · [Source and decisions](../DECISIONS.md) · [Historical results](../real/REPORT.md) · [Raw records](evidence/)

## Why the old app failed

* PDFKit returned embedded zero characters. The old SQL string ended in the middle of a page. Two independent failures occurred on [Best Buy page 4](../real/evidence/pdfkit.log) and [American Express page 176](../real/evidence/annotated-stock-error.txt). The writer now binds page data with explicit lengths. Zero characters become spaces in the extracted text only.
* Two Intel 8-K PDFs have truncated cross-reference data. The [recovery code](../app/recovery.blood) checks for complete objects and constructs a replacement table in memory. Both files now open, reindex and export. Leafmark recovered 214 and 5 pages with 386,474 and 9,854 characters. [Paperless stored both originals](evidence/finance-ngx-index.tsv) with the same page counts and zero searchable characters in both. [PDFium rejected both](evidence/blind/sampling.json). Recovery has narrow structural checks. A parse cannot establish that every rendered page is correct.
* [The serial profile](evidence/baseline.log) exposed the cost of long PDFs. Across 12,013 pages PDFKit took 35.06 s, text copying and normalization took 0.15 s, and SQL inserts with the trigram index took 6.47 s. These are instrumented stage totals from a separate run. Short invoices hid this cost. Six independent readers now overlap extraction, while one writer commits in enumeration order. Read-ahead stops after six submissions or 48 MB of outstanding input. A single file can exceed that threshold. Digital batches commit at 32 items or after a completed item passes 200 ms. OCR imports commit each document. The Unicode word index reduced the measured full-set FTS allocation from [420,909,056 bytes](../real/evidence/finance-leaf-check.txt) to [63,819,776 bytes](evidence/finance-leaf-check.txt). Infix queries now need a scan.
* The earlier build with only the embedded-zero workaround took 154.05 s and missed two documents. The new time is 3.39× faster on that input. The three-trial 84-file median fell from 35.73 to 11.70 s, a 3.05× speedup on equal successful imports. **Peak memory rose** against that earlier Leafmark by 52.13% on the full set and 42.84% on the 84 files. Both peaks stayed below Paperless.

## Import through first search

Lower time, sampled RSS and allocated disk are better. Ratios divide Paperless elapsed time by Leafmark elapsed time. Percentages give the change from Paperless to Leafmark. All storage sizes in this table include the archived originals. Counts use distinct documents.

| Workload | Leafmark s | Paperless s | Speedup | Documents/s, Leafmark / Paperless |
|---|---:|---:|---:|---:|
| FinanceBench, 363 PDFs, 53,803 pages | 45.390 | 107.689 | 2.37× | 8.00 / 3.37 |
| 84 cited filings, 12,013 pages, median | 11.700 | 21.600 | 1.85× | 7.18 / 3.89 |
| PaperRust, 200 digital and 30 scans, 297 pages | 28.298 | 39.091 | 1.38× | 8.13 / 5.88 |

| Workload | Median sampled RSS MiB, Leafmark / Paperless | Peak RSS MiB, Leafmark / Paperless | Peak change | Archive MiB, Leafmark / Paperless | Disk change |
|---|---:|---:|---:|---:|---:|
| Full | 953 / 1,826 | 1,133 / 2,047 | −44.66% | 944.06 / 1,215.95 | −22.36% |
| Cited | 638 / 1,607 | 744 / 1,756 | −57.64% | 224.06 / 289.23 | −22.53% |
| Mixed | 179 / 1,783 | 953 / 1,898 | −49.80% | 12.06 / 30.43 | −60.36% |

The [final executable](evidence/recheck/finance-leaf.log) completed another fresh full import in **41.59 s** (2.59× against the same reference run). Peak sampled RSS was 1,168 MiB, 42.94% below the reference. The [second archive](evidence/recheck/finance-leaf-check.txt) reproduced all original bytes and [all 53,803 page records](evidence/recheck/matched-pages.txt), including extracted text, page numbers, modes and OCR boxes. The primary table keeps the first observation.

The three alternating 84-file pairs took 11.700 / 21.600, 13.015 / 22.122 and 10.584 / 21.544 s. Each [archive check](evidence/annotated-check.txt) found 165,527,662 bytes, identical digests and equal page counts. All six first searches found 77 filings. The larger and mixed comparisons each have one reference import. No uncertainty interval is implied. [Raw times, memory samples and percentiles](evidence/resources.csv) · [Immediate Paperless snapshot](evidence/finance-ngx-before.txt) · [After reopening](evidence/finance-ngx-check.txt) · [Leafmark verification](evidence/finance-leaf-check.txt)

In the full archive all inputs were accounted for. Paperless counted the five duplicate rejections as failed tasks. Leafmark flagged the two recoveries and 213 pages without text while OCR was disabled. The first query was a readiness check. It did not return identical results. [Comparing IDs by digest](evidence/blind/revenue-diff.tsv) found four documents with “revenues” but no exact “revenue” in Leafmark. The short recovered Intel filing matched only in Leafmark. Paperless found 336, Leafmark found 333, and Leafmark found 337 with `revenue*`. No result counts were forced equal.

## Search

Each value is a count of queries, not a count summed over repeat trials. Each row has one labeled source. A top-five hit means that source was among the first five distinct documents. The page column requires that the first page returned for that source matches an annotated page. The Paperless document API did not expose a structured page hit, so it has no comparable page score. The known-source test cannot measure all relevant documents or general precision.

| Archive and probe | n | Leafmark first / top five | Paperless first / top five | Leafmark correct page |
|---|---:|---:|---:|---:|
| Full, original question | 150 | 98 / 130 | 0 / 1 | 16 |
| Full, phrase | 189 | 47 / 111 | 44 / 103 | 70 |
| Full, formatted number | 142 | 99 / 133 | 77 / 132 | 86 |
| Cited 84, question | 150 | 120 / 142 | 1 / 1 | 17 |
| Cited 84, phrase | 189 | 81 / 139 | 75 / 134 | 84 |
| Cited 84, number | 142 | 115 / 138 | 115 / 137 | 90 |
| Held-out source, phrase | 276 | 97 / 208 | 102 / 214 | 162 |
| Held-out source, number | 267 | 103 / 198 | 96 / 186 | 124 |

[Full scores](evidence/scores.csv) · [84-file scores](evidence/matched/scores.csv) · [Independent scores](evidence/blind/scores.csv) · [Miss classification](evidence/misses.csv)

**What changed.** On the full set the [earlier build](../real/evidence/summary.csv) retrieved the source in the first five for 0 questions, 90 phrases and 116 numbers. Correct pages were 0, 62 and 60. The [first fix](evidence/initial-queries/summary.csv) reached 130, 96 and 129 source hits. It over-rewarded repetition in long filings. The final rule favors the best phrase page, uses a bounded repetition bonus and accounts for document length. It ranks complete numbers by exact frequency with a small BM25 correction. The stricter matcher distinguishes a balance of 1,500 from 1,500,000. Questions rank by keywords and document labels. Grouping once per document cut full-set question p95 from 282.66 to 107.06 ms without changing source or page counts. A trade-off remains. Compared with the first fix, phrase hits in the smaller 84-file archive fell from 145 to 139 while full-set hits rose from 96 to 111.

**What still fails.** These retrieval rules do not compute financial answers. Even when a question identifies an issuer and year, the filing can contain many similar tables. Only 16 of 150 questions reached a cited page on the full set. Both labeled FinanceBench runs informed development. The separate [PDFium sample](evidence/blind/sampling.json) excluded all 84 cited digests. It used 277 other readable filings in the same database. Decisions on ranking did not use these scores. On those independent targets, Paperless led by six phrase hits, Leafmark led by 12 number hits, and the two were close overall. This is one collection with repeated occurrences, not evidence of general superiority.

To distinguish extraction failures from rank misses I reissued each of the 224 failed full-set and held-out phrase or number lookups with the known file as a metadata filter, outside all timing. For 219 the target and cited page were present. This includes 65 of 68 held-out phrase misses, 68 of 69 held-out number misses, 77 of 78 full-set phrase misses and all nine full-set number misses. The missed held-out phrases matched a median of 66 documents. Of the 17 held-out phrases Paperless alone found in its top five, 15 were present when restricted to the source. The remaining misses include differences in reading order, character extraction and word boundaries. [The diagnostic](driver/diagnose.blood) uses the normal search command. It never supplies filenames to a scored query.

### Request latency

Medians of three per-trial percentiles, in milliseconds. The last column shows p95 for only the probes where both found the labeled document in their first five, with the intersection size in parentheses. The normal ratio compares all requests.

| Archive and probe | Leafmark p50 / p95 | Paperless p50 / p95 | p95 speedup | Shared hits, Leafmark / Paperless p95 |
|---|---:|---:|---:|---:|
| Full, question | 86.92 / 107.06 | 8.42 / 36.95 | 0.35× | Only one |
| Full, phrase | 8.87 / 17.93 | 58.20 / 105.46 | 5.88× | 13.31 / 97.07 (99) |
| Full, number | 6.59 / 8.55 | 44.14 / 86.86 | 10.16× | 8.18 / 86.19 (132) |
| Cited, question | 25.24 / 31.30 | 8.49 / 13.42 | 0.43× | Only one |
| Cited, phrase | 6.69 / 9.19 | 42.43 / 87.21 | 9.49× | 8.14 / 82.99 (129) |
| Cited, number | 5.96 / 7.17 | 28.25 / 74.43 | 10.38× | 7.27 / 69.71 (136) |
| Held out, phrase | 7.77 / 13.46 | 52.59 / 124.64 | 9.26× | 10.35 / 117.18 (197) |
| Held out, number | 6.17 / 9.22 | 51.45 / 92.06 | 9.98× | 7.93 / 92.06 (179) |

Full-set p95 varied from 105.8 to 112.0 ms for questions, 17.7 to 19.2 ms for phrases and 7.9 to 8.8 ms for numbers in Leafmark. Paperless ranges were 32.5–41.5, 105.2–105.6 and 86.2–87.1 ms. Leafmark’s full-set question p95 took 2.90× as long. The engines interpret questions differently. Paperless returned no rows for 143 of 150 questions, while Leafmark ran a broad keyword search for each. Both completed all 4,515 HTTP requests per engine without error. Ranks and page scores were stable across repetitions. [Per-trial full results](evidence/summary.csv) · [Cited](evidence/matched/summary.csv) · [Independent](evidence/blind/summary.csv)

Both sides used the PaperRust API client, 10 warmups and the same seeded query order. Paperless ran as a resident server. An authenticated loopback adapter launched the stock Leafmark CLI per request and returned IDs and first matched pages in display order. Both asked for five IDs, with syntax-appropriate quoting. Timings include client and transport work. They exclude UI rendering. They do not isolate the search engine alone.

## PaperRust mixed files and scans

[All 230 originals](evidence/s4-leaf-check.txt) matched on [both sides](evidence/s4-ngx-check.txt). This uses the published mixed-document generator, 1 Hz probes, load driver and unique-word recall function. The deployment, native database and language choice differ from the published environment. The 30 scans contain German synthetic text. Both used English recognition with no deskew or rotation correction requested. Leafmark used Vision on blank-text pages, Paperless used Tesseract through OCRmyPDF in auto mode. Their OCR models and archive PDF behavior differ. These results do not compare German-trained models.

* [Vision](evidence/s4-leaf-ocr.json) median and minimum unique-word recall were 100%. [Tesseract](evidence/s4-ngx-ocr.json) median was 89.5%, minimum 84.4%. No scans were missing. This metric ignores duplicate words, order and extra output.
* [Load test](evidence/s4-summary.txt) with one client, 10 warmups and 50 measured requests for each term in each of three runs. For the rare term both found t017, t088 and t151. Leafmark median p50 / p95 was 5.4 / 6.1 ms versus 7.0 / 9.0 ms, a 1.48× p95 speedup. Throughput was 184.69 versus 127.64 requests/s. For Rechnung the corresponding values were 6.2 / 6.6 versus 7.6 / 9.5 ms, a 1.44× p95 speedup, and 161.00 versus 118.40 requests/s. First search counts differed, 165 versus 164. Both returned no result for Versicherung.
* During import all 29 [Leafmark](evidence/s4-leaf-probe.json) and 39 [Paperless](evidence/s4-ngx-probe.json) probes succeeded. Their payloads differed. Treat them as availability checks.

## Invoice regression

The [saved sweep](evidence/invoices/sweep.csv) covers 13,000 queries per system on generated invoices. Both returned the correct document for all 10,000 positive queries. Leafmark also returned the correct page for each one.

Of 1,000 queries in each negative group, Leafmark returned no documents for any of the three groups. Paperless returned documents for 15 changed cents, 292 shortened decimals and all 1,000 comma substitutions. The test treats alternative spellings as different strings. Locale-aware search can intentionally match both decimal separators. See the [scoring rules](README.md) and [replay command](replay.sh).

## Further tests

[Seven Blood tests](evidence/test.log) exercised the real AppKit controls, import child, navigation, amount highlight, metadata, filters, export, recovery, duplicate rollover and malformed files. A 257-path test verified all 83 distinct originals. [Failure tests](evidence/stress.log) moved four problematic sources offline, rebuilt text from archived bytes and compared exports. They also exercised a sparse file over the limit, overwrite refusal, simultaneous imports of the same 100 files, and migration of the previous index with edited metadata. [Interrupted import](evidence/restart.log) killed a process between commits, retried the source and verified all 200 pages, no pending marker and database integrity.

## Method and limits

* Apple M5, 10 CPUs, 24 GiB, macOS 27.2.1, Blood 0.0.25. [Import build](evidence/versions-import.txt) and [final build](evidence/versions.txt). The final revision changed query ranking, number matching, highlights and import-report counts. Extraction, recovery, storage and index creation stayed identical. The search trials use the final executable and the original populated databases. [Earlier ranking results](evidence/initial-queries/) are separate.
* Both apps ran natively on the same Mac. Paperless used the [official release](https://github.com/paperless-ngx/paperless-ngx/releases/tag/v3.6.3), Granian, SQLite, Tantivy, Redis, Celery with five single-thread workers and a consumer. Each test stack had disposable paths, credentials and loopback listeners. Leafmark used PDFKit and SQLite FTS5. No containers, virtual machines or remote services were used. The comparison lock serializes participating projects. Background OS work, filesystem caches and other load remain. Each RSS file starts with load averages and the command.
* For real filings the timer started at folder submission with provisioned, empty databases and ready services. It included processing, drain and the first count query. Paperless task polling adds about 0–0.5 s plus command time. On Leafmark the call blocks through commit. Duplicate rejection and OCR-off settings were explicit. Additional upstream work includes thumbnails, tasks and classification hooks. The applications have different feature sets and [deployment models](../README.md#capability-matrix).
* The sampler records process groups and descendants at roughly 0.5 s intervals for real imports. It includes the launchers and short-lived converters it observes. Shared pages can be counted more than once and short peaks can be missed. Import RSS includes no browser. These medians describe the job, not idle RAM. Disk uses allocated KiB from du. WAL checkpointing changes totals. Full-set storage uses the immediate measurement and the 84-file summary takes the median of three snapshots. Paperless storage includes data, media, indexes, logs and thumbnails. The [installed footprint](evidence/installed.txt) was 404 KiB versus 2,583,548 KiB (−99.98%) for the unpacked release, frozen environment and native tool prefix. This is a deployment-specific comparison. It excludes preinstalled OS frameworks, system interpreters, Tesseract, caches, development tools and browser packages.
