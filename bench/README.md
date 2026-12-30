# Reproduce the comparison

Use a fresh directory containing this project's sources. Run from the project root. Use macOS on Apple silicon, the Blood version and cache settings from the [build guide](../README.md), uv, curl, jq, Xcode tools, Python 3 and English Tesseract. Allow network access during provisioning only. The scripts use loopback ports 18639 and 18640. Check that both are free. All inputs are generated. Keep the corpus folders separate from the consumption directory. Paperless removes successfully consumed feed copies.

```sh
mkdir -p .lab evidence
(cd app && "$BC" build --release -o ../Leafmark)
(cd bench && "$BC" build --release -o run)
bash bench/setup.sh
bash bench/test.sh
bash bench/inventory.sh
bash bench/extra.sh auth
bash bench/repeat.sh upstream
bash bench/prepare-baseline.sh
bash bench/repeat.sh bulk
python3 bench/watch.py series bash bench/series.sh
bench/run more
python3 bench/watch.py dedup bash bench/dedup.sh
python3 bench/watch.py series bash bench/increments.sh
bash bench/stage-pairs.sh
python3 bench/watch.py series bash bench/bulk-pairs.sh
python3 bench/roles.py evidence/{upstream,bulk,tuned,browser,ui}.rss
bench/run report >evidence/summary.txt
```

- The upstream source tarball supplies the frozen uv environment. The official binary release tarball supplies the production source and prebuilt web UI. Both downloads are verified. Redis persistence and SQLite paths are local to `.lab/up`. If interrupted, use `bash bench/stop.sh` for the running instance launched here. Confirm the recorded PIDs still belong to this instance before stopping a stale run. Never run against a pre-existing database or service.
- The CLI wrapper acquires `/tmp/blood-apps-comparison.lock` via flock for each timed phase. Running a command directly bypasses that protection. The first full upstream ingestion can take many minutes. Its first three lines record service readiness, ingestion start and completion of queueing. Polls report elapsed ns since ingestion start and the number of API hits for the shared term. A stalled run is incomplete even when the command exits normally.
- The source paths in the truth manifest are relative to `.lab`. `set` holds 10,000 distinct originals. `delta` holds the next 100. `duplicates` contains copies of the first 100. `scans` holds six raster PDFs. The original workers get separate copies. The first five incremental fixtures were also used to preflight a separate smoke database. A 100-document recovery test uses a separate scratch archive.
- Each invocation of `queries` schedules three alternating pairs. Each has a startup probe, eight warmups, 100 unique known amounts and 20 absent amounts. The API client uses the reference's own token and API. The native client opens the archive anew for every command. Query log columns are index, amount, ns, expected positive, any result, unique correct document, correct reported page. A false final flag on an upstream row means the API does not report a hit page. The extra batch lookup run tests all 10,000 native page results.
- RSS logs contain monotonic elapsed ns, summed RSS in KiB, then PID to [parent, KiB, program]. The sampler runs outside that group. The first reference run used group membership. Subsequent sampling also follows child links for Chromium. RSS can count shared mappings more than once and miss short-lived processes. See [method and results](../BENCHMARK.md).

### Integrity and memory breakdown

Run these after full ingest, before adding incremental fixtures. Use the exact check-out paths. The equality check uses SQLite's command line readfile function and a temporary import of the manifest. Its CSV row gives system, joined records, matching amounts and identical originals. For Leafmark it joins the expected physical page too.

```sh
bash bench/validate.sh
bash bench/check-local.sh .lab/base.sqlite
bash bench/equality.sh upstream
bash bench/equality.sh .lab/base.sqlite
python3 bench/roles.py evidence/{upstream,bulk,browser,ui}.rss
bench/run report
```

The role splitter labels a process by executable or parent. The unclassified column includes shell wrappers and the Blood driver. The same lock can cover consecutive measurements with `python3 bench/watch.py series bash SCRIPT`. Child samplers then reuse the inherited lock file description. The first upstream run fetched its token during ingest after the initial smoke test. The reproduction instructions fetch the same credential before timing. Do not share `.lab/secret`, `.lab/auth`, databases or service logs.

The baseline helper reverses [the batching patch](group-commits.patch) in an isolated copy. It saves the current release in `.lab/tuned` and selects the pre-batching binary for the first run. [series.sh](series.sh) selects the release again, imports the same corpus, then runs the full lookup, query, desktop, additions, scan and duplicate phases. The additional two pairs use filesystem clones of the same set, each in a separate working directory. The generator's extra two batches are distinct and have their own [manifest](../evidence/extra.csv). The matched duplicate test enables the reference's built-in rejection setting only on disposable feed copies. Each server restart closes the previous group. A fresh machine may need to accept the desktop tools' normal first-launch prompts.
