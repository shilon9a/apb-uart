#!/usr/bin/env bash
set -euo pipefail

# Keep the coverage database and logs in sim/.
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

usage() {
    echo 'Usage: bash uart_random.sh base | random SEED [SEED ...]' >&2
}

run_reg() {
    local test_name=$1
    local seed=$2
    local run_name="${test_name}_s${seed}"

    ./simv_random +UVM_TESTNAME="$test_name" +ntb_random_seed="$seed" \
        +FRAMES_PER_DIR=500 \
        -cm line+cond+branch+tgl+fsm+assert -cm_dir uart_random.vdb \
        -cm_name "$run_name" -l "regress_log/${run_name}.log"
}

case "${1:-}" in
    base)
        if (( $# != 1 )); then
            usage
            exit 2
        fi

        mkdir -p regress_log
        run_reg uart_smoke_test 1
        run_reg uart_rx_fifo_test 1
        run_reg uart_tx_fifo_test 1
        run_reg uart_rx_error_test 1

        for seed in 1 2 3; do
            run_reg uart_rx_mix_test "$seed"
        done
        ;;
    random)
        shift
        if (( $# == 0 )); then
            usage
            exit 2
        fi

        for seed in "$@"; do
            if [[ ! $seed =~ ^[1-9][0-9]*$ ]]; then
                printf 'Invalid seed: %s. Pass each seed as a separate integer.\n' "$seed" >&2
                exit 2
            fi
        done

        mkdir -p regress_log
        for seed in "$@"; do
            run_reg uart_random_test "$seed"
        done
        ;;
    *)
        usage
        exit 2
        ;;
esac
