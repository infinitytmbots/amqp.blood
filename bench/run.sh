#!/usr/bin/env bash
# Runs the same work with this library, amqplib (Node), amqp091-go and lapin (Rust), in turns, and
# prints the median speed of each and the processor time it needs. Needs a RabbitMQ server whose queue `blood_amqp_bench` may be deleted.
# Usage, from the package root: bash bench/run.sh amqp://127.0.0.1:5672 [rounds]
set -euo pipefail
url=${1:?the address of a RabbitMQ server}
rounds=${2:-5}
root=$(cd "$(dirname "$0")/.." && pwd)
work=${BENCH_WORK:-$(mktemp -d)}
[ -n "$work" ] || exit 1
[ -n "${BENCH_WORK:-}" ] || trap 'rm -rf -- "$work"' EXIT
mkdir -p "$work/amqp"
tar -C "$root" --exclude .blood --exclude .git --exclude bench --exclude docs -cf - . | tar -C "$work/amqp" -xf -
cp -R "$root/bench" "$work/"
# Only the root of a workspace can name the compiler.
toolchain=$(sed -n 's/^ *toolchain: //p' "$root/package.blood")
sed '/^ *toolchain:/d' "$root/package.blood" > "$work/amqp/package.blood"
echo "Workspace { members: [\"amqp\", \"bench\"], toolchain: $toolchain }" > "$work/workspace.blood"
(cd "$work" && blood pkg lock && blood build bench.main -o "$work/blood-bench") >&2
(cd "$work/bench/node" && npm install --silent --no-audit --no-fund) >&2
(cd "$work/bench/go" && go mod tidy && go build -o "$work/go-bench" .) >&2
(cd "$work/bench/rust" && cargo build --release --quiet --target-dir "$work/target") >&2
python3 "$root/bench/compare.py" "$work" "$url" "$rounds"
