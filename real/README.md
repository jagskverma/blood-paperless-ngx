# Reproduce the real-document comparison

See [the results](REPORT.md). This directory contains a comparison harness. It does not change the Leafmark app, its default database or the parent benchmark results. The earlier synthetic invoice run and this test measure different workloads.

## Sources

* [Paperless-ngx v3.6.3](https://github.com/paperless-ngx/paperless-ngx/releases/tag/v3.6.3) runs from its release archive with the release-tag lockfile. Its dependencies and GPL notices remain in the private installation. The [Tantivy discussion](https://github.com/paperless-ngx/paperless-ngx/discussions/11352) reports performance on personal data, which is unsuitable as a shared input.
* [PaperRust’s comparison](https://paperrust.org/benchmark/) supplies a runnable benchmark for Paperless-ngx. The [pinned harness](https://github.com/paperrust/paperrust/tree/af41551730e880f9547ff5fd22898a000aab4013/tools/bench-arm) includes the document generator, API client, interactive probe, search load driver and scan recall metric. The comparison uses those functions and the S4 corpus. PaperRust is GPLv3. Its checkout with license is downloaded separately. No PaperRust service is needed.
* [FinanceBench](https://github.com/patronus-ai/financebench/tree/cc39aeb4afdf33909ee1412188bf89035950c2eb) supplies real filings and public evidence annotations. It was designed for financial question answering. Our adaptation scores **source retrieval**. No model generates answers. See [Patronus AI’s dataset terms](https://huggingface.co/datasets/PatronusAI/financebench) and [the paper](https://arxiv.org/abs/2311.11944). The dataset card specifies CC BY-NC 4.0. Use for noncommercial evaluation and respect the source documents’ rights. This report publishes IDs, file digests, page references and measurements. The PDFs and annotation text stay in disposable storage.

## Replay existing evidence

From this directory use macOS, Apple silicon, Xcode command-line tools and Blood 0.0.25. This step needs no downloads or running services. The replay script uses [saved evidence](evidence/) and a fresh temporary directory.

```sh
export BC="$(command -v blood)"
export XDG_CACHE_HOME="$PWD/.lab/cache"
mkdir -p "$XDG_CACHE_HOME"
(cd driver && "$BC" lint && "$BC" test --release && "$BC" build --release -o ../run)
./run resources
bash replay.sh
```

The replay script checks all three summaries against copies of the raw measurements in a temporary directory.

## Fresh run

Use a fresh copy of the project. The scripts write to the copy’s evidence directory. Use at least 16 GiB free for transient installations, public data, indexes and compile caches. Additional host tools are Bash, Python 3, uv, curl, jq, OpenSSL, sqlite3, Tesseract with eng, and standard macOS shell utilities. APFS clone copies use macOS cp -c. Check [versions](evidence/versions.txt). The platform uses its system PDFKit, Vision, SQLite, and local time. A fresh setup downloads the two pinned public input archives, Paperless, and Conda tools. It does not reuse a running Paperless deployment.

```sh
# Start in paperless-ngx/ with BC set as above.
export XDG_CACHE_HOME="$PWD/.lab/cache"
mkdir -p "$XDG_CACHE_HOME"
(cd app && "$BC" build --release -o ../Leafmark)
cd real
bash prepare.sh
bash compare.sh
bash replay.sh
```

The script checks loopback ports 18639–18641. Redis has persistence disabled. The script initializes empty SQLite databases with a synthetic administrator and a local secret. It copies all inputs before submission. Paperless can delete files in its disposable feeds. The source copies remain intact. Jobs take the sibling-project advisory lock at /tmp/blood-apps-comparison.lock during measurement. Waits for that lock do not enter individual timings. Never run twice against the same scratch tree. Check for live services in the scratch tree before removing it. Do not publish the .lab directory or any of its contents.

## Test boundaries and language choices

* Blood in [driver](driver/) controls the ingest clock, completion checks, probe selection, source and page scoring, latency percentiles and sampled memory summaries. Test cases cover construction of probes, mapping by digest, page errors and failures. The product code is independent of these scripts.
* [nul.patch](nul.patch) is the only change in the isolated fallback build. Blood replaces U+0000 with a space when reading extracted text. This avoids premature truncation when SQL reaches the system C API. The original BLOB stays unchanged. The patch does not repair malformed PDFs or change search. [inspect.m](inspect.m) uses Objective-C to inspect PDFKit UTF-16 output before it enters Blood. An in-app test after conversion could not isolate whether the NUL came from PDFKit or the bridge. It runs only in diagnostics.
* [dependency.py](dependency.py), [probe.py](probe.py), [client.py](client.py) and [s4_quality.py](s4_quality.py) call the published Python benchmark functions directly. Reimplementing them in Blood would weaken parity. [bridge.py](bridge.py) gives the existing native CLI an authenticated loopback read endpoint with a matching result shape. The same persistent HTTP client can then test both targets. This avoids adding a second query engine or modifying Leafmark. Timing includes the Python adapter and process launch for each Leafmark request. Its results keep the first distinct IDs in the CLI’s 101 page rows, plus the first page for each ID. Its count is capped and never used for quality scores. The in-load list probe is a liveness check because the payloads differ.
* The shell scripts handle installation, migrations, file cloning, job and service lifetimes, input and output checks, and test order. They reuse [the existing isolated runner](../bench/), including its Python process sampler and flock wrapper. jq reads JSONL, SQLite checks stored bytes and metadata, shasum checks file digests. Blood invokes shell entry points for system commands. These scripts avoid porting package manager workflows, POSIX process groups, the published Python client or Darwin process enumeration into the app. The deployment has no dependency on any of these comparison tools.
