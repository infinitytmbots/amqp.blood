// Usage: URL TASK MESSAGES BODY_BYTES. See bench.blood.
use futures_lite::StreamExt;
use lapin::{options::*, types::FieldTable, BasicProperties, Channel, Connection, ConnectionProperties, Result};
use std::time::Instant;

const Q: &str = "blood_amqp_bench";

async fn publish(ch: &Channel, body: &[u8]) -> Result<impl std::future::Future<Output = Result<lapin::Confirmation>>> {
    ch.basic_publish("".into(), Q.into(), BasicPublishOptions::default(), body, BasicProperties::default()).await
}

async fn sync(ch: &Channel) -> Result<()> {
    let options = QueueDeclareOptions { passive: true, durable: true, ..Default::default() };
    ch.queue_declare(Q.into(), options, FieldTable::default()).await.map(|_| ())
}

#[tokio::main]
async fn main() -> Result<()> {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let (task, n, body) = (args[1].as_str(), args[2].parse::<usize>().unwrap(), vec![b'x'; args[3].parse().unwrap()]);
    let connection = Connection::connect(&args[0], ConnectionProperties::default()).await?;
    let ch = connection.create_channel().await?;
    ch.queue_delete(Q.into(), QueueDeleteOptions::default()).await?;
    ch.queue_declare(Q.into(), QueueDeclareOptions { durable: true, ..Default::default() }, FieldTable::default()).await?;
    if task != "publish" {
        ch.confirm_select(ConfirmSelectOptions::default()).await?;
    }
    let mut from = Instant::now();
    match task {
        "publish" => {
            for _ in 0..n {
                let _ = publish(&ch, &body).await?;
            }
            sync(&ch).await?;
        }
        "confirm" => {
            for i in 1..=n {
                let _ = publish(&ch, &body).await?;
                if i % 1000 == 0 {
                    ch.wait_for_confirms().await?;
                }
            }
            ch.wait_for_confirms().await?;
        }
        "confirm-each" => {
            for _ in 0..n {
                publish(&ch, &body).await?.await?;
            }
        }
        _ => {
            for _ in 0..n {
                let _ = publish(&ch, &body).await?;
            }
            ch.wait_for_confirms().await?;
            ch.basic_qos(300, BasicQosOptions::default()).await?;
            from = Instant::now();
            let options = BasicConsumeOptions { no_ack: task == "consume-no-ack", ..Default::default() };
            let mut consumer = ch.basic_consume(Q.into(), "".into(), options, FieldTable::default()).await?;
            let mut bytes = 0;
            for _ in 0..n {
                let d = consumer.next().await.unwrap()?;
                bytes += d.data.len();
                if task == "consume" {
                    d.acker.ack(BasicAckOptions::default()).await?;
                }
            }
            assert_eq!(bytes, n * body.len());
            sync(&ch).await?;
        }
    }
    let took = from.elapsed().as_secs_f64();
    ch.queue_delete(Q.into(), QueueDeleteOptions::default()).await?;
    println!("{took}");
    Ok(())
}
