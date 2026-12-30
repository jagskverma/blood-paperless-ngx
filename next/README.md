# Leafmark rerun

[Results](REPORT.md) · [App](../README.md) · [Implementation choices](../DECISIONS.md) · [Raw results](evidence/)

The production binary is the normal Blood release in the project root. The comparison runs the full Paperless-ngx 3.6.3 server, consumer, workers, SQLite/Tantivy database and Redis. It does not import any comparison code into the app. Use only public test data in these scripts.

## Replay saved scores

Run from this folder on an Apple silicon Mac with the Xcode command line tools and Blood 0.0.25. The replay does not need the PDFs, Python clients or either running app.

```sh
export BC="$(command -v blood)"
export XDG_CACHE_HOME="$PWD/.lab/cache"
mkdir -p "$XDG_CACHE_HOME"
(cd driver && "$BC" lint && "$BC" test --release && "$BC" build --release -o ../run)
bash replay.sh
```

The scorer replays each recorded order, matches IDs by SHA-256, and checks all per-query scores, summaries and sampled import resource totals against saved results. Leafmark and Paperless IDs differ. Raw query TSV columns are zero-based probe index, elapsed ns, HTTP status, ordered IDs and optional matched page numbers. A dash means none. The separate truth.tsv contains the question or digest identifier, document name and one-based page references. The raw zeros for Paperless page hits mean this endpoint returns no matched page number.

## New comparison

Use a fresh project copy with 20 GiB free. Check [observed tools](evidence/versions.txt). Install the macOS command line tools, Blood, uv, curl, Python 3, jq and Tesseract with English data. The shell scripts use APFS clone copies. Run from the project root, with BC defined as above. Use a logged-in desktop for the AppKit test. The test brings its own window to the foreground.

```sh
export XDG_CACHE_HOME="$PWD/.lab/cache"
mkdir -p "$XDG_CACHE_HOME"
(cd app && "$BC" build --release -o ../Leafmark)
(cd bench && "$BC" build --release -o run)
bench/run corpus
cd next
bash prepare.sh
bash tests.sh
bash stress.sh >evidence/stress.log 2>&1
bash compare.sh
bash blind.sh prepare
bash blind.sh run
./run diagnose >evidence/misses.csv
bash replay.sh
bash invoices.sh prepare
bash browser-setup.sh
python3 bench/watch.py series bash invoices.sh reference
python3 bench/watch.py series bash invoices.sh paired
python3 bench/watch.py series bash recheck.sh
bash invoice-report.sh
bash audit.sh
```

The installer downloads the pinned official release, its frozen Python dependency tree, the two pinned public data archives, and the comparison tools. The sources, versions and legal notices are described in [the input record](../real/README.md#sources) and [project decisions](../DECISIONS.md). The code checks upstream release and corpus digests. Do not copy the scratch folder, credentials, PDFs or annotation text into a public repository. The [FinanceBench card](https://huggingface.co/datasets/PatronusAI/financebench) lists CC BY-NC 4.0. The saved records contain measurements, file names, hashes and source references.

The original and each repeated import start with fresh databases. Disposable copies go into the Paperless feed. Ports 18639–18641 must be available on loopback. Scripts use the sibling comparison lock in /tmp during timed jobs. Order across suites can vary with the lock queue. Each suite is serial. Empty setup, downloads, and lock waits are outside the import clock. Wait for all jobs to finish before removing next/.lab. Test credentials and the extracted comparison environment stay there. The command sequence is for a new run. Do not reuse partially filled databases.

For the development profile run `bash restore.sh`, `bash profile.sh` and `bash baseline.sh` after preparation. [previous.patch](previous.patch) recreates the pre-fix sources under .lab without editing the app. [profile.sh](profile.sh) applies the old temporary NUL workaround and adds three timing counters. The [diagnostic RSS trace](evidence/pipeline.rss) for the first parallel prototype is historical. It predates the final ranking and AppKit changes. The first import binary and the final query binary have separate hashes in [versions-import.txt](evidence/versions-import.txt) and [versions.txt](evidence/versions.txt). [ranking.patch](ranking.patch) restores the first ranking, number matcher and UI report from the final sources. [revised.sh](revised.sh) preserved the first query results, reopened the same databases for the final retrieval comparison, and ran [recheck.sh](recheck.sh) on fresh storage. A clean reproduction can use the current binary throughout, with no patching. The pre-fix [financial run](../real/REPORT.md) remains separate.

## Input and scoring rules

* [prepare.sh](prepare.sh) pins FinanceBench cc39aeb4 and PaperRust af415517. The 368 submitted PDFs contain 363 distinct byte streams. The 84-file subset contains every distinct filing cited by the public 150 questions. Both the 84-file archive and the same targets among all 363 filings were used to compare ranking rules during development. The PDFium sample uses other targets. Its scores were excluded from ranking decisions.
* The [Blood probe generator](driver/prompts.blood) takes the longest two-to-five alphabetic word sequence and longest formatted numeric token from each annotated passage. These use the same selection rules as the prior comparison. The table separates these from complete questions. A numeric token may be a different line item from the answer. Only document and page retrieval are scored. One labeled source is not an exhaustive list of all relevant sources.
* [independent.py](independent.py) excludes every cited digest before reading text. For each remaining digest it orders PDF pages by a hash of the digest and page index and reads the first eight or fewer with PDFium. [Blood](driver/independent.blood) takes the first eligible phrase of at least three words and the first qualifying number for that document. Their pages may differ. Filings with no qualifying token contribute no probe of that type. [sampling.json](evidence/blind/sampling.json) records pages and parser failures. The extraction engine, the selection code and the inputs are independent of both search result lists. An exact-page miss can still be another valid occurrence.
* [client.py](client.py) runs a single client for each system, 10 warmups, then three alternating trials. Probe order is shuffled with seed 8471 plus the trial number. Both use the same HTTP client. Paperless is a resident authenticated service. The local adapter launches a fresh Leafmark CLI for each request. It emits the first five distinct IDs in the normal displayed order, taking the first matching page for each. Repeated pages after the first carry no extra credit. Timings include those transport costs. These are not UI rendering or pure index latency.
* [driver/report.blood](driver/report.blood) treats failure and empty results as misses, excludes non-200 responses from latency and separately computes latency on the intersection of successful top-five hits. Percentiles are nearest rank per trial. A reported median across trials is the median of the three percentiles. Each quality denominator counts probes once. The same probes are reused across all trials.
* [PaperRust](https://github.com/paperrust/paperrust/tree/af41551730e880f9547ff5fd22898a000aab4013/tools/bench-arm) provides the generator, 1 Hz probe, HTTP client, load function and OCR word recall. This is its portable mixed-import and search subset. We run native SQLite instead of the published container deployment and use English on each side. The German input, 200 digital PDFs and 30 scans, is unchanged. The only generator adjustment is the local DejaVu font path. Use care with comparisons to German plus English OCR. The probe payloads differ and only indicate availability. The published load test uses 10 warmups then 50 requests per term and repetition with one client. The rare term has three known document matches.
* [invoices.sh](invoices.sh) reuses the earlier deterministic 10,000 two-page invoices for a separate regression test. The original benchmark client uses the native CLI and full authenticated API responses. In addition, the [Blood exhaustive test](driver/sweep.blood) takes every amount and generates three near misses for every tenth invoice. [sweep.py](sweep.py) shuffles 13,000 unique strings with seed 458 and uses the same PaperRust HTTP client with alternating 100-request blocks. Each side receives ten warmups. The scorer requires exactly one correct source for a positive and an empty HTTP 200 response for a literal negative. Commas are tested as spelling differences. A locale-aware search may treat a comma as a decimal separator. The page column applies only to Leafmark. Its clock and response sizes differ from the financial HTTP comparison. [bench/README.md](../bench/README.md) documents the source generator and metrics.

## Language and tooling audit

The [Blood driver](driver/) owns import timing, progress polling, probe construction, success metrics and percentile reporting. The original invoice regression uses the [Blood harness](../bench/main.blood). [App tests](../app/tests.blood) exercise the actual native UI and stored originals. The native binding boundary and the rationale for keeping ARC and dispatch in Objective-C are in [DECISIONS.md](../DECISIONS.md).

Shell scripts handle isolated provisioning, file cloning, services, process termination, byte comparisons, and stepping through the timed jobs. They reuse the original benchmark infrastructure. SQLite shell functions support offline readfile checks. jq processes the input JSONL and server responses. [watch.py](../bench/watch.py) performs advisory locking and Darwin process sampling. [bridge.py](bridge.py), [dependency.py](dependency.py), [client.py](client.py), [probe.py](probe.py) and [s4_quality.py](s4_quality.py) integrate the publisher’s Python functions and adapt the CLI to the authenticated HTTP client. Reimplementing the published routines in Blood would change the test.

The separate PDFium reader uses the comparison environment’s Python binding. Using PDFKit or Paperless text would give one system control of the holdout labels. The development-only [rank experiment](rank-experiments.py) and [later study](ranking-study.py) use the SQLite module to compare score aggregates on the same extracted pages without repeatedly rebuilding the product. [dev-check.sh](dev-check.sh) adapts a single pilot pass to the Blood scorer and references the previous Paperless run solely for diagnosis. [The pilot](evidence/pilot.csv) is excluded from all reported trial medians. The [profile](profile.sh) uses a C counter at the existing FFI boundary to sum timings measured by Blood. The OS script tools and Python libraries add no build or runtime dependency to Leafmark.


[interactive.sh](interactive.sh) uses the original Playwright driver and the Leafmark window readiness event. [ui-time.zsh](ui-time.zsh) captures both start and stdout events in one shell clock without buffering the child output. The Blood process runner otherwise returns the command output at termination, seven seconds after the event. [interfaces.blood](driver/interfaces.blood) processes steady samples and reports the role split. The [audit](audit.sh) uses Darwin nm, otool, file and du to check exported symbols, linked libraries and installed allocation. [read-db.sh](../bench/read-db.sh) supports read-only SQLite checks on a cleanly closed WAL archive when Darwin cannot create a missing shared memory file. Never use immutable access on a live database.


The exploratory score comparisons are historical. [Candidate results](evidence/ranking-choices.txt) use a pilot database called .lab/pipeline.sqlite. To inspect the same rules on a fresh run, `python3 ranking-study.py` uses the third 84-file import instead. Differences in document order can change ties. The study is separate from scoring the actual clients. The earlier `dev-check.sh` and `rank-experiments.py` require that pilot database.
