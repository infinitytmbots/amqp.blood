#!/usr/bin/env bash
# Installs the library into a fresh app, exactly as README.md shows, from a local copy of this
# repository, and runs the first example. Needs a RabbitMQ server: by default the one that README.md
# starts, or the port in AMQP_PORT.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
version=$(sed -nE 's/^ *version: "([^"]+)".*/\1/p' "$root/package.blood")
toolchain=$(grep -E '^ *toolchain: ' "$root/package.blood")
# Without it, the example fails for whoever has another Blood. CI has only this one, and wouldn't notice.
for page in README.md docs/index.md; do
    grep -Fxq -- "$toolchain" "$root/$page" || { echo "$page doesn't have $toolchain" >&2; exit 1; }
done
work=$(mktemp -d)
[ -n "$work" ] || exit 1
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/repo" "$work/app" "$work/cache"
tar --exclude .blood --exclude .git -C "$root" -cf - . | tar -C "$work/repo" -xf -
git -C "$work/repo" init -q
git -C "$work/repo" add -A
git -C "$work/repo" -c user.name=ci -c user.email=ci@example.invalid commit -qm copy
git -C "$work/repo" tag "v$version"
cd "$work/app"
python3 - "$root/README.md" "file://$work/repo" "${AMQP_PORT:-5672}" <<'P'
import re, sys
from pathlib import Path
code = re.findall(r"```rust\n(.*?)```", Path(sys.argv[1]).read_text(), re.S)
Path("package.blood").write_text(code[0].replace("https://github.com/infinitytmbots/amqp.blood", sys.argv[2]))
Path("main.blood").write_text(code[1].replace("amqp://localhost", f"amqp://localhost:{sys.argv[3]}"))
P
export BLOOD_PKG_ALLOW_LOCAL=1 BLOOD_PKG_CACHE="$work/cache"
blood pkg lock
blood check
blood run app.main 2>&1 | tee out.txt
grep -q "Hello, Blood!" out.txt
