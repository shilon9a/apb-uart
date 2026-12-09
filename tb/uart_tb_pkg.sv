package uart_tb_pkg;

    timeunit 1ns;
    timeprecision 1ps;

    import uvm_pkg::*;

    `include "uvm_macros.svh"

    // Transaction items
    `include "apb_item.sv"
    `include "uart_item.sv"

    // Agent configurations
    `include "apb_agent_cfg.sv"
    `include "uart_agent_cfg.sv"

    // APB agent
    `include "apb_sequencer.sv"
    `include "apb_driver.sv"
    `include "apb_monitor.sv"
    `include "apb_agent.sv"

    // UART agent
    `include "uart_sequencer.sv"
    `include "uart_driver.sv"
    `include "uart_monitor.sv"
    `include "uart_agent.sv"

    // Register model and integration
    `include "uart_reg.sv"
    `include "uart_reg_block.sv"
    `include "uart_reg_adapter.sv"
    `include "uart_reg_predictor.sv"

    // Environment
    `include "uart_env_cfg.sv"
    `include "uart_virtual_sequencer.sv"

    `include "uart_scoreboard.sv"
    `include "uart_apb_subscriber.sv"
    `include "uart_serial_subscriber.sv"

    `include "uart_env.sv"

    // Sequences
    `include "apb_base_seq.sv"
    `include "uart_base_seq.sv"
    `include "uart_base_vseq.sv"
    `include "uart_smoke_vseq.sv"
    `include "uart_rx_error_vseq.sv"
    `include "uart_rx_fifo_vseq.sv"
    `include "uart_rx_mix_vseq.sv"
    `include "uart_tx_fifo_vseq.sv"
    `include "uart_random_cfg.sv"
    `include "uart_random_rx_seq.sv"
    `include "uart_random_vseq.sv"

    // Tests
    `include "uart_base_test.sv"
    `include "uart_smoke_test.sv"
    `include "uart_rx_error_test.sv"
    `include "uart_rx_fifo_test.sv"
    `include "uart_rx_mix_test.sv"
    `include "uart_tx_fifo_test.sv"
    `include "uart_random_test.sv"

endpackage
