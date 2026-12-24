// Usage: URL TASK MESSAGES BODY_BYTES. See bench.blood.
package main

import (
	"bytes"
	"context"
	"fmt"
	"os"
	"strconv"
	"time"

	amqp "github.com/rabbitmq/amqp091-go"
)

func check(err error) {
	if err != nil {
		panic(err)
	}
}

func main() {
	url, task, q := os.Args[1], os.Args[2], "blood_amqp_bench"
	n, err := strconv.Atoi(os.Args[3])
	check(err)
	size, err := strconv.Atoi(os.Args[4])
	check(err)
	message := amqp.Publishing{Body: bytes.Repeat([]byte("x"), size)}
	connection, err := amqp.Dial(url)
	check(err)
	defer connection.Close()
	ch, err := connection.Channel()
	check(err)
	_, err = ch.QueueDelete(q, false, false, false)
	check(err)
	_, err = ch.QueueDeclare(q, true, false, false, false, nil)
	check(err)
	ctx := context.Background()
	confirmed := make([]*amqp.DeferredConfirmation, 0, 1000)
	publish := func() {
		c, err := ch.PublishWithDeferredConfirm("", q, false, false, message)
		check(err)
		confirmed = append(confirmed, c)
	}
	wait := func() {
		for _, c := range confirmed {
			if ok, err := c.WaitContext(ctx); err != nil || !ok {
				panic("not confirmed")
			}
		}
		confirmed = confirmed[:0]
	}
	from := time.Now()
	switch task {
	case "publish":
		for i := 0; i < n; i++ {
			check(ch.PublishWithContext(ctx, "", q, false, false, message))
		}
		_, err = ch.QueueDeclarePassive(q, true, false, false, false, nil)
		check(err)
	case "confirm":
		check(ch.Confirm(false))
		from = time.Now()
		for i := 1; i <= n; i++ {
			publish()
			if i%1000 == 0 {
				wait()
			}
		}
		wait()
	case "confirm-each":
		check(ch.Confirm(false))
		from = time.Now()
		for i := 0; i < n; i++ {
			publish()
			wait()
		}
	default:
		check(ch.Confirm(false))
		for i := 1; i <= n; i++ {
			publish()
		}
		wait()
		check(ch.Qos(300, 0, false))
		from = time.Now()
		deliveries, err := ch.Consume(q, "", task == "consume-no-ack", false, false, false, nil)
		check(err)
		total := 0
		for i := 0; i < n; i++ {
			d := <-deliveries
			total += len(d.Body)
			if task == "consume" {
				check(d.Ack(false))
			}
		}
		if total != n*size {
			panic("some messages are incomplete")
		}
		_, err = ch.QueueDeclarePassive(q, true, false, false, false, nil)
		check(err)
	}
	took := time.Since(from).Seconds()
	_, err = ch.QueueDelete(q, false, false, false)
	check(err)
	fmt.Println(took)
}
