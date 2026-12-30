#!/bin/bash
# Recreate this from a saved pre-fix checkout in .lab/old-app. Isolate changes from product.
set -euo pipefail
if ! test -d .lab/old-app;then echo "Pre-fix checkout required in .lab/old-app";exit 1;fi
cp -R .lab/old-app .lab/profile
(
cd .lab/profile
patch -p0 <../../../real/nul.patch
sed -i '' '/extern service Mac {/a\
    fn record(a:u64,b:u64,c:u64) = "lm_record"
' main.blood
sed -i '' '/^        Mac.page(i)/i\
        let a=std.perf.now_ns()
/^        Mac.page(i)/a\
        let b=std.perf.now_ns()
/^        Mac.exec("INSERT INTO page/i\
        let c=std.perf.now_ns()
/^        Mac.exec("INSERT INTO page/a\
        Mac.record(b-a,c-b,std.perf.now_ns()-c)
' archive.blood
cat >>platform.m <<'END'
static uint64_t t[4];
void lm_record(uint64_t a,uint64_t b,uint64_t c){ t[0]+=a;t[1]+=b;t[2]+=c;t[3]++; }
__attribute__((destructor)) static void print_stats(void) {
    fprintf(stderr,"pages=%llu PDFKit_ns=%llu copy_and_normalize_ns=%llu insert_with_fts_ns=%llu\n",t[3],t[0],t[1],t[2]);
}
END
"$BC" build --release -o ../profile-bin
)
