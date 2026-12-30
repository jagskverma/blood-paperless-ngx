set -eu
for engine in "$2" "$3"; do
  python3 bench/watch.py "$1-$engine" bash load.sh "$1" "$engine" >evidence/"$1-$engine.log" 2>&1
  tail -4 evidence/"$1-$engine.log"
done
