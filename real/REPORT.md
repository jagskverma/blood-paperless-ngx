# Real filing and OCR comparison

**Historical run.** See the [new benchmark](../next/REPORT.md) for the corrected release. These measurements used the earlier implementation.

[Reproduction and sources](README.md) · [Raw observations](evidence/) · [Blood driver](driver/) · [One-line test patch](nul.patch)

## What changed on real documents

The 10,000-invoice result in the [original measurement](../BENCHMARK.md) does not predict performance on long financial reports. Unmodified Leafmark failed the full import. Paperless-ngx v3.6.3 retained all distinct inputs. Leafmark with one isolated text fix still rejected two PDFs. Paperless completed the full import faster.

The [published PaperRust test](https://paperrust.org/benchmark/) exercises Paperless-ngx with generated files. I used its mixed-document workload and also built separate real SQLite archives from the [public FinanceBench release](https://github.com/patronus-ai/financebench/tree/cc39aeb4afdf33909ee1412188bf89035950c2eb). No existing archive or personal files were accessed. The full set tests coverage. The 84 documents cited by the 150 questions test retrieval and import under matched inputs. FinanceBench evaluates answers in its original use. The results here measure retrieval of sources.

## Matched repeat test on the 84 cited filings

The unmodified app [stopped again after eight commits](evidence/annotated-stock-error.txt). The American Express 2022 10-K contains embedded zero characters starting on page 176. All complete Leafmark runs on real filings use the isolated fix. Three alternating fresh imports started with Leafmark, followed by Paperless each time.

| Metric | Paperless-ngx | Leafmark with isolated fix |
|---|---:|---:|
| Time in seconds, trial 1 | 21.023 | 36.045 |
| Trial 2 | 21.097 | 34.974 |
| Trial 3 | 21.068 | 35.729 |
| Median documents per second | 3.99 | 2.35 |
| Median pages per second | 570.20 | 336.23 |
| Median peak RSS, MiB | 1,733.06 | 520.63 |
| Median allocated archive, KiB | 295,208 | 311,360 |

**Paperless-ngx imported 1.70× as fast.** Leafmark needed 69.59% more time, 69.96% less peak sampled RSS and 5.47% more archive space. [All six archives](evidence/annotated-check.txt) had 84 distinct originals, 12,013 pages and 165,527,662 bytes of original content. All originals matched the inputs byte for byte. Every run returned 77 documents for revenue. Extracted character counts differed by about 0.33%. Different extraction and search engines can still yield different results. See [trial metrics](evidence/resources.csv).

### Search on the same 84 documents

Both databases from trial 3 were reopened and checked again. All document hashes matched. Each service returned HTTP 200 for all 1,443 lookups. Scores below are per trial. The hit counts were stable on all three passes. [Matched result summary](evidence/matched/summary.csv) · [Every score](evidence/matched/scores.csv) · [Paperless verification](evidence/matched/matched-ngx-check.txt) · [Leafmark verification](evidence/matched/matched-leaf-check.txt)

| Probe | Paperless source at 1 / top 5 | Leafmark source at 1 / top 5 | Leafmark correct page in top 5 |
|---|---:|---:|---:|
| Original questions, 150 | 1 / 1 | 0 / 0 | 0 |
| Evidence phrases, 189 | 75 / 134 | 71 / 130 | 79 |
| Formatted numbers, 142 | 115 / 137 | 85 / 129 | 66 |

Paperless retrieved the cited filing in the top five for 70.9% of phrases and 96.5% of formatted numbers. Leafmark reached 68.8% and 90.8%. It often opened another occurrence before the annotated page, including 63 of the 129 successful number lookups. The Paperless document search response does not identify a matching page. A source hit does not imply the right page is visible.

| Probe | Paperless p50 / p95 ms | Leafmark p50 / p95 ms | Both found source | Paired Paperless p50 / p95 ms | Paired Leafmark p50 / p95 ms |
|---|---:|---:|---:|---:|---:|
| Questions | 8.91 / 14.28 | 7.10 / 10.02 | 0 | — | — |
| Phrases | 43.18 / 87.68 | 10.21 / 13.95 | 119 | 38.19 / 81.01 | 9.67 / 12.87 |
| Numbers | 28.84 / 72.75 | 5.60 / 6.95 | 128 | 27.30 / 68.86 | 5.60 / 7.00 |

Each column uses the median of three trial percentiles. On joint hits, Paperless p95 divided by Leafmark p95 was **6.30× for phrases and 9.83× for numbers**. The p95 ranges for matched phrases were 79.51–81.07 ms and 12.47–14.22 ms respectively. These ratios apply only to the measured search paths. Leafmark orders documents by descending import ID and matching pages in page order. Paperless uses its own search ranking. Neither provided useful source retrieval from full-length questions.

## Full public set

One fresh ingest per configuration. Both received all 368 PDFs in the same source tree. SHA-256 identifies 363 unique documents and five duplicates.

| Metric | Paperless-ngx | Leafmark with isolated fix |
|---|---:|---:|
| Time through first completed revenue search | 113.569 s | 154.054 s |
| Distinct originals retained and verified | 363 | 361 |
| Pages retained | 53,803 | 53,584 |
| Documents with nonempty text | 361 | 361 |
| Documents returned for revenue | 336 | 336 |
| Peak sampled RSS | 2,109,712 KiB | 762,336 KiB |
| Allocated archive after import | 1,248,464 KiB | 1,311,480 KiB |

Leafmark took 35.65% longer, with 63.87% less peak sampled RSS and 5.05% more allocated storage. Paperless was 1.36× faster. Different preservation outcomes prevent treating this as an equal-output speed ratio. [Paperless import](evidence/finance-ngx.log) · [Leafmark import](evidence/finance-leaf.log) · [Paperless audit](evidence/finance-ngx-before.txt) · [Leafmark audit](evidence/finance-leaf-before.txt).

* [Stock failure](evidence/stock-failure.log) occurred with [seven committed documents](evidence/stock-count.log) in this traversal. An isolated reproduction on BESTBUY_2023_8K_dated-2023-04-12.pdf found an embedded zero in [PDFKit output](evidence/pdfkit.log) at page 4, UTF-16 offset 203. The C string passed to SQLite ended mid-statement. The [separate build](nul.patch) replaces embedded zero characters with spaces in extracted text only. The project executable and app sources are unchanged.
* Two Intel filings [have unreadable trailer or cross-reference data](evidence/damaged.log). [Leafmark rejected both](evidence/rejections.log). Paperless retained 214 and 5 pages, respectively, with [zero characters](evidence/finance-ngx-index.tsv). All 361 shared file hashes have the same page counts. Leafmark reports 213 pages without text, which can include blank or image-only pages. Neither of these damaged documents is an annotated target.

### Searching the full set

Both services returned HTTP 200 for all 1,443 searches each. Rankings by success count were stable across the three trials. The two extra stored files on Paperless had no text. They remain in the original archive, so the smaller matched archive is the stricter comparison.

| Probe | Paperless source at 1 / top 5 | Leafmark source at 1 / top 5 | Leafmark correct page in top 5 |
|---|---:|---:|---:|
| Published questions, 150 | 0 / 1 | 0 / 0 | 0 |
| Evidence phrases, 189 | 46 / 103 | 37 / 90 | 62 |
| Formatted numbers, 142 | 80 / 132 | 56 / 116 | 60 |

The full questions worked poorly in both keyword search boxes. Leafmark treated a whole question as one literal and returned nothing on all 150. Paperless returned no results on 143. For evidence phrases Paperless found the source in the first five 54.5% of the time, compared with 47.6% for Leafmark. For numbers the respective rates were 93.0% and 81.7%. Of 116 number hits, Leafmark showed the annotated page first in 60 cases and an earlier page in the other 56.

Median of three trial percentiles, in milliseconds. The right columns limit each comparison to probes where both found the correct filing.

| Probe | Paperless p50 / p95 | Leafmark p50 / p95 | Joint hits | Paired Paperless p50 / p95 | Paired Leafmark p50 / p95 |
|---|---:|---:|---:|---:|---:|
| Questions | 8.82 / 40.73 | 9.56 / 15.99 | 0 | — | — |
| Phrases | 59.11 / 108.98 | 22.05 / 35.47 | 79 | 56.98 / 98.75 | 20.23 / 28.88 |
| Numbers | 47.31 / 90.64 | 6.51 / 7.73 | 115 | 38.38 / 90.63 | 6.42 / 7.54 |

On joint hits, Paperless p95 divided by Leafmark p95 was 3.42× for phrases and 12.02× for numbers. The first Leafmark pass had higher latency than later passes. Paired p95 ranges were 26.45–43.13 ms for Leafmark phrases and 98.37–103.64 ms for Paperless phrases. See [all trial summaries](evidence/summary.csv), [individual scores](evidence/scores.csv) and [ground truth IDs](evidence/truth.tsv).

## Published mixed PDF workload

I used [PaperRust’s S4 files and benchmark code](https://github.com/paperrust/paperrust/tree/af41551730e880f9547ff5fd22898a000aab4013/tools/bench-arm), generated with the pinned seed and a local DejaVu Sans path. Both archives [received](evidence/s4.sha256) the same 200 digital PDFs and 30 noisy, skewed image PDFs. [Paperless](evidence/s4-ngx-check.txt) and [stock Leafmark](evidence/s4-leaf-check.txt) retained all 230 originals with 297 pages. Both ran automatic OCR in English, with no extra cleaning, deskew or rotation pass. Leafmark uses Vision on image-only pages and records word regions. Paperless uses Tesseract via OCRmyPDF and wrote 30 searchable derivative PDFs.

| Metric | Paperless-ngx | Stock Leafmark |
|---|---:|---:|
| One import through search | 36.705 s | 28.878 s |
| Successful interactive probes during import | 37/37 | 30/30 |
| Median scan word recall, 30 scans | 89.5% | 100% |
| Lowest scan word recall | 84.4% | 100% |
| Rare search p50 / p95 in ms | 7.2 / 9.4 | 5.2 / 6.3 |
| Rare requests per second | 124.48 | 182.05 |
| Common search p50 / p95 in ms | 7.8 / 10.1 | 7.1 / 7.7 |
| Peak sampled RSS in KiB | 1,954,448 | 926,624 |
| Media and data in KiB | 31,172 | 13,376 |

Leafmark’s mixed import was 1.27× as fast, with 52.59% less sampled peak RSS and 57.09% less archive space. A single pass cannot establish variability. The original benchmark’s scan metric measures recall of distinct expected tokens at least four characters long. It ignores extra words and token order. Perfect recall does not mean perfect transcription. See individual scores for [Paperless](evidence/s4-ngx-ocr.json) and [Leafmark](evidence/s4-leaf-ocr.json).

For each search term, the published single-client load function ran three batches of 50 requests after 10 warmups per batch. The table gives medians of batch metrics. Both consistently returned exactly the three expected files for *Zwetschgenröster*. Leafmark’s p95 was 33.0% lower for that query. *Rechnung* matched 162 documents on Paperless and 211 on Leafmark, which matches substrings within compound words. The common query does different work. The [20 published terms](evidence/s4-terms.txt) included one other difference. Paperless returned no hits for *Versicherung* and Leafmark returned hits. [Summary and rare file IDs](evidence/s4-summary.txt) · [Paperless load](evidence/s4-ngx-load.jsonl) · [Leafmark load](evidence/s4-leaf-load.jsonl).

This is a portable subset of the published benchmark. The original uses Docker, PostgreSQL, processor affinity, Paperless 3.4.2 and German plus English OCR. Here both apps used native macOS, SQLite and English because Leafmark specifies en-US. The generated documents are German. We adapted folder submission and the completion clock and requested IDs for the post-ingest load. The in-flight probe alternated lists and searches each second. Its response fields differ, so it only checks availability. We did not run the original multi-user or bulk editing scenarios. These timings should not be compared directly with the publisher’s numbers.

## Protocol and interpretation

Each ingest timer starts with an empty, provisioned archive and ready background services. It includes folder submission, work, queue drain where applicable, and one completed search for revenue or Rechnung. Paperless progress comes from completed task rows sampled about every 0.5 s. Leafmark's synchronous import returns after commit. A successful query alone does not establish ingestion correctness. We checked each archive separately, including hashes, stored originals, task outcomes and page counts. Timers exclude download, schema provisioning, server start and post-run integrity checks.

Both run natively on one [Apple M5 Mac with 24 GiB](evidence/versions.txt). No browser, VM or container ran in either path. Paperless used SQLite, Tantivy, the folder consumer, a one-shot submission command, Granian, Redis, and five Celery worker processes with one thread per worker. Leafmark used its native executable, PDFKit and SQLite FTS5 trigrams. Paperless also produces thumbnails, task history and sometimes PDF derivatives. Digital tests disabled OCR. The default product configurations differ in concurrency and in archive features. Timing captures the cost of those choices. The data supports comparisons of those configurations on these inputs.

The raw .rss logs record process names, parentage, machine load at launch and process-tree RSS samples about every 0.5 s. The tree includes the measurement wrapper’s child scripts and helper processes. Summed RSS can count shared pages more than once and miss short peaks. It excludes OS services outside the process tree. Medians in resources.csv cover the sampled job lifetime, including service initialization and shutdown. They are not idle memory. Disk is allocated KiB from du after import, media plus data for Paperless and the archive for Leafmark, excluding executables, environment, input staging and the test scripts. APFS cloning and transient WAL files can affect this measure. No system cache purge or CPU pinning was used.

### Retrieval definition

* Same annotation order and three seeded shuffles. The series starts with 10 warm-up requests per engine. Each trial uses one client for 481 lookups per engine. Each query returns up to five IDs. HTTP timings include transport, authentication, server work and response transfer. The direct native app has no HTTP API. Its adapter launches the real CLI per request and returns distinct documents from the first 101 matching pages. URLs use identical query strings. For literal searches the adapter removes outer syntax quotes because Leafmark already treats all input as one literal. This is an end-to-end client comparison. A hot Paperless service and repeated CLI launches have different fixed costs.
* The 150 questions are passed through unchanged apart from TSV whitespace escaping. There is no question answering, query rewriting or semantic model. Separately, [Blood](driver/prompts.blood) extracts the longest contiguous span of two to five letter-only words by character count from each annotated evidence passage. It also selects the token with the most digits among formatted numeric tokens of at least four digits containing a comma or decimal point. Neither system’s indexed text is used to choose probes. These evidence lookups are easier than the original questions. Numbers can be financial line items unrelated to the answer.
* A success at rank 1 or within the first five means the published source file’s SHA-256 was returned. It credits byte-identical duplicate names. This tests known-source recall. Other relevant filings are not exhaustively labeled, so it cannot establish precision. A page success requires Leafmark’s first matching page for that returned source to be one of the annotated pages. [FinanceBench uses zero-based pages](https://github.com/patronus-ai/financebench/blob/cc39aeb4afdf33909ee1412188bf89035950c2eb/README.md), converted to one-based PDF positions. The Paperless document endpoint does not provide a matched page field. Its page column is unavailable, even though the raw numeric accumulator contains zeros.
* The scorer includes failed requests as retrieval misses and excludes non-200 responses from latency. Empty 200 responses count as misses but enter overall latency. Paired latency uses only cases where both retrieved the correct document in the first five. Percentiles use the nearest rank per trial. Stable repeated rankings on a single database are not independent quality samples.
