#!/usr/bin/env bash
# Runs the tests that need a RabbitMQ server, in a temporary container bound to loopback.
# Usage, from the package root: bash .github/scripts/integration.sh {plain|alarm|tls|restart} [image]
set -euo pipefail
umask 077
export BLOOD_NO_VERDICT_CACHE=1
unset AMQP_TEST_URL AMQP_TEST_STEP AMQP_TEST_GLOBAL_QOS AMQP_TEST_CONSUMER_TIMEOUT
step=${1:-}
image=${2:-rabbitmq:4}
port=35691
work=$(mktemp -d)
[ -n "$work" ] || exit 1
container=
cleanup() {
    if [[ -n "$container" ]]; then docker rm -f "$container" >/dev/null || true; fi
    rm -rf -- "$work"
}
trap cleanup EXIT

# Asking the server itself would create files that it can't read later, so this reads its log.
until_ready() {
    for ((i=0; i<120; i++)); do
        if [[ $(docker logs "$container" 2>&1 | grep -c "startup complete") -ge $1 ]]; then return 0; fi
        sleep 1
    done
    docker logs "$container" >&2
    return 1
}

start() {
    mkdir -p "$work/conf"
    { echo 'loopback_users = none'; echo 'deprecated_features.permit.global_qos = true'; cat; } > "$work/conf/90-test.conf"
    chmod -R a+rX "$work"
    container=$(docker run -d --hostname amqp-blood-test -p "127.0.0.1:$port:$1" -v "$work/conf/90-test.conf:/etc/rabbitmq/conf.d/90-test.conf:ro" -v "$work:/tls:ro" "$image")
    until_ready 1
}

# Waits until the test has connected. How long it takes to compile differs a lot between computers.
until_connected() {
    for ((i=0; i<300; i++)); do
        if [[ -n $(docker exec "$container" rabbitmqctl -q --no-table-headers list_connections pid 2>/dev/null) ]]; then return 0; fi
        sleep 1
    done
    return 1
}

case "$step" in
    plain)
        start 5672 </dev/null
        # Consumers have only had a time limit of their own since RabbitMQ 4.3.
        if [[ $image != *:3* ]]; then export AMQP_TEST_CONSUMER_TIMEOUT=1; fi
        AMQP_TEST_GLOBAL_QOS=1 AMQP_TEST_URL="amqp://127.0.0.1:$port" blood test --timeout 100 scenario_tests.blood live_tests.blood fault_tests.blood
        ;;
    alarm)
        start 5672 </dev/null
        docker exec "$container" rabbitmqctl set_vm_memory_high_watermark absolute 1MB
        (until_connected; sleep 5; docker exec "$container" rabbitmqctl set_vm_memory_high_watermark 0.6 >/dev/null) &
        AMQP_TEST_STEP=alarm AMQP_TEST_URL="amqp://127.0.0.1:$port" blood test --timeout 100 live_tests.blood -k 'memory alarm'
        wait
        ;;
    tls)
        (
            cd "$work"
            openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -subj /CN=BloodLocalTestCA -days 2 \
                -keyout ca.key -out ca.crt -addext 'basicConstraints=critical,CA:TRUE' -addext 'keyUsage=critical,keyCertSign,cRLSign'
            openssl req -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -subj /CN=localhost -keyout server.key -out server.csr
            printf '%s\n' 'subjectAltName=DNS:localhost' 'basicConstraints=critical,CA:FALSE' 'keyUsage=critical,digitalSignature' \
                'extendedKeyUsage=serverAuth' > extensions
            openssl x509 -req -in server.csr -days 2 -CA ca.crt -CAkey ca.key -CAcreateserial -out server.crt -extfile extensions
        ) 2>/dev/null
        start 5671 <<'CONF'
listeners.ssl.default = 5671
ssl_options.cacertfile = /tls/ca.crt
ssl_options.certfile = /tls/server.crt
ssl_options.keyfile = /tls/server.key
ssl_options.verify = verify_none
ssl_options.versions.1 = tlsv1.3
CONF
        export AMQP_TEST_STEP=tls AMQP_TEST_URL="amqps://localhost:$port?cacertfile=$work/ca.crt"
        blood test --timeout 100 live_tests.blood scenario_tests.blood
        # Again with AWS-LC, in a copy: as a dependency of this package, everybody who uses it would need to allow its C code.
        mkdir "$work/awslc"
        tar --exclude .blood --exclude .git -cf - . | tar -C "$work/awslc" -xf -
        cd "$work/awslc"
        perl -pi -e 's/tls\.Unaudited/tls.awslc.Sys, tls.awslc.Live/' live_tests.blood scenario_tests.blood
        perl -pi -e 's/^    deps: \[\n/$&        Dep { name: "tls.awslc", source: .Blood, allow_ffi: true, caps: [.Fs, .Random] }\n/' package.blood
        blood pkg lock
        blood test --timeout 100 live_tests.blood scenario_tests.blood
        ;;
    restart)
        start 5672 </dev/null
        (until_connected; sleep 1; docker kill -s KILL "$container" >/dev/null; sleep 2; docker start "$container" >/dev/null) &
        AMQP_TEST_STEP=restart AMQP_TEST_URL="amqp://127.0.0.1:$port" blood test --timeout 100 live_tests.blood -k 'server is killed' --show-output
        wait
        ;;
    *) echo "Usage: bash $0 {plain|alarm|tls|restart} [image]" >&2; exit 2 ;;
esac
