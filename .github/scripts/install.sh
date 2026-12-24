#!/usr/bin/env bash
# Installs the library into a fresh app, exactly as README.md shows, from a local copy of this
# repository, and runs the first example. Needs a RabbitMQ server: by default the one that README.md
# starts, or the port in AMQP_PORT.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d)
[ -n "$work" ] || exit 1
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/repo" "$work/app" "$work/cache"
tar --exclude .blood --exclude .git -C "$root" -cf - . | tar -C "$work/repo" -xf -
git -C "$work/repo" init -q
git -C "$work/repo" add -A
git -C "$work/repo" -c user.name=ci -c user.email=ci@example.invalid commit -qm copy
git -C "$work/repo" tag v0.1.0
cd "$work/app"
python3 - "$root/README.md" "file://$work/repo" "$root/package.blood" "${AMQP_PORT:-5672}" <<'P'
import re, sys
from pathlib import Path
code = re.findall(r"```rust\n(.*?)```", Path(sys.argv[1]).read_text(), re.S)
toolchain = re.search(r"toolchain: .*", Path(sys.argv[3]).read_text())[0]
package = code[0].replace("https://github.com/infinitytmbots/amqp.blood", sys.argv[2])
Path("package.blood").write_text(package.replace('name: "app"', f'name: "app"\n    {toolchain}', 1))
Path("main.blood").write_text(code[1].replace("amqp://localhost", f"amqp://localhost:{sys.argv[4]}"))
P
export BLOOD_PKG_ALLOW_LOCAL=1 BLOOD_PKG_CACHE="$work/cache"
blood pkg lock
blood check
blood run app.main 2>&1 | tee out.txt
grep -q "Hello, Blood!" out.txt
