# Source from the project root, inside a subshell.
export LAB="$PWD/.lab"
export REF="$LAB/paperless-ngx-3.6.3"
export T="$LAB/up"
export PATH="$REF/.venv/bin:$LAB/tools/bin:$PATH"
export DYLD_FALLBACK_LIBRARY_PATH="$LAB/tools/lib:/usr/lib"
export MAGIC="$LAB/tools/share/misc/magic.mgc"
export PAPERLESS_SECRET_KEY="$(cat "$LAB/secret")"
export PAPERLESS_REDIS=redis://127.0.0.1:18639
export PAPERLESS_DBENGINE=sqlite PAPERLESS_DATA_DIR="$T/data" PAPERLESS_MEDIA_ROOT="$T/media"
export PAPERLESS_CONSUMPTION_DIR="$T/inbox" PAPERLESS_CONSUMER_RECURSIVE=true
export PAPERLESS_OCR_MODE="${LEAF_MODE:-off}" PAPERLESS_TASK_WORKERS=5 PAPERLESS_THREADS_PER_WORKER=1
export PAPERLESS_SCRATCH_DIR="$T/tmp" PAPERLESS_TIME_ZONE=UTC
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
export PYTHONNOUSERSITE=1
export PAPERLESS_STATICDIR="$LAB/release/static" PAPERLESS_CONSUMER_STABILITY_DELAY=0.25
export PAPERLESS_ALLOWED_HOSTS="127.0.0.1,localhost"
export OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES
export BASE=http://127.0.0.1:18640
