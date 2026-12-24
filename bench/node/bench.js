// Usage: URL TASK MESSAGES BODY_BYTES. See bench.blood.
const { connect } = require("amqplib");
const { once } = require("node:events");

async function main() {
    const [url, task, count, size] = process.argv.slice(2);
    const n = Number(count), body = Buffer.alloc(Number(size), "x"), q = "blood_amqp_bench";
    const connection = await connect(url);
    const ch = task === "publish" ? await connection.createChannel() : await connection.createConfirmChannel();
    await ch.deleteQueue(q);
    await ch.assertQueue(q);
    const send = async () => { if (!ch.publish("", q, body)) await once(ch, "drain"); };
    let from = process.hrtime.bigint();
    if (task === "publish") {
        for (let i = 0; i < n; i++) if (!ch.publish("", q, body)) await once(ch, "drain");
        await ch.checkQueue(q);
    } else if (task === "confirm") {
        for (let i = 1; i <= n; i++) {
            if (!ch.publish("", q, body)) await once(ch, "drain");
            if (i % 1000 === 0) await ch.waitForConfirms();
        }
        await ch.waitForConfirms();
    } else if (task === "confirm-each") {
        for (let i = 0; i < n; i++) { ch.publish("", q, body); await ch.waitForConfirms(); }
    } else {
        for (let i = 0; i < n; i++) await send();
        await ch.waitForConfirms();
        await ch.prefetch(300);
        from = process.hrtime.bigint();
        let left = n, bytes = 0;
        await new Promise((done, failed) => {
            ch.consume(q, (m) => {
                // Deleting the queue at the end cancels the consumer.
                if (!m) return;
                bytes += m.content.length;
                if (task === "consume") ch.ack(m);
                if (--left === 0) done();
            }, { noAck: task === "consume-no-ack" }).catch(failed);
        });
        if (bytes !== n * body.length) throw new Error("some messages are incomplete");
        await ch.checkQueue(q);
    }
    const took = Number(process.hrtime.bigint() - from) / 1e9;
    await ch.deleteQueue(q);
    await connection.close();
    console.log(took);
}
main().catch((e) => { console.error(e); process.exit(1); });
