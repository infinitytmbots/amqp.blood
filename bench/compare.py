"""Runs the four programs that run.sh has built, in turns, and compares them.

The server is often the slowest part, and then all clients look alike. So this also measures how much
processor time each client takes for a message, with starting up and filling the queue left out as far
as possible: it subtracts a run with almost no messages.
"""
import os
import statistics
import subprocess
import sys

work, url, rounds = sys.argv[1], sys.argv[2], int(sys.argv[3])
CLIENTS = {
    "amqp.blood": [f"{work}/blood-bench"],
    "amqplib": ["node", f"{work}/bench/node/bench.js"],
    "amqp091-go": [f"{work}/go-bench"],
    "lapin": [f"{work}/target/release/bench"],
}
JOBS = [
    ("publish", 200_000, 200), ("confirm", 200_000, 200), ("confirm-each", 3_000, 200), ("consume", 200_000, 200),
    ("consume-no-ack", 200_000, 200), ("publish", 20_000, 20_000), ("consume", 20_000, 20_000),
]


def run(client, task, count, size):
    """Returns the seconds the work took, and the seconds of processor time for the whole program."""
    process = subprocess.Popen(CLIENTS[client] + [url, task, str(count), str(size)], stdout=subprocess.PIPE)
    out = process.stdout.read()
    _, status, used = os.wait4(process.pid, 0)
    process.returncode = status
    if status:
        sys.exit(f"{client} failed at {task}")
    return float(out), used.ru_utime + used.ru_stime


speed, effort = {}, {}
for number in range(rounds):
    for job in JOBS:
        for client in CLIENTS:
            took, busy = run(client, *job)
            _, idle = run(client, job[0], 1, job[2])
            speed.setdefault((job, client), []).append(job[1] / took)
            effort.setdefault((job, client), []).append((busy - idle) / job[1] * 1e6)
    print(f"round {number + 1} of {rounds}", file=sys.stderr)

print("| | " + " | ".join(CLIENTS) + " |\n|---|" + "---|" * len(CLIENTS))
for job in JOBS:
    name = f"{job[0]}, {job[2]:,} bytes"
    print(f"| {name}, messages per second | " + " | ".join(f"{statistics.median(speed[job, c]):,.0f}" for c in CLIENTS) + " |")
    print(f"| {name}, processor time per message | " + " | ".join(f"{statistics.median(effort[job, c]):.1f} us" for c in CLIENTS) + " |")
for key, values in speed.items():
    print(key, " ".join(f"{v:,.0f}" for v in sorted(values)), file=sys.stderr)
