class uart_smoke_vseq extends uart_base_vseq;

    `uvm_object_utils(uart_smoke_vseq)

    function new(string name = "uart_smoke_vseq");
        super.new(name);
    endfunction

    virtual task body();

        uart_send_seq rx_seq;

        uvm_status_e op_status;
        uvm_reg_data_t rx_value;

        `uvm_info("UART_SMOKE",
                  "Starting UART smoke test",
                  UVM_LOW)

        // 1. Configure UART
        configure_uart(
            1'b1,       // TX enable
            1'b1,       // RX enable
            1'b0,       // Parity enable
            1'b0,       // Odd parity
            16          // Baud divider
        );

        // 2. Test UART TX
        `uvm_info("UART_SMOKE",
                  "Testing UART TX",
                  UVM_LOW)

        p_sequencer.cfg.ral.txdata.write(
            op_status,
            32'h55
        );

        if (op_status != UVM_IS_OK)
            `uvm_fatal("UART_SMOKE", "TXDATA write failed")

        wait_tx_idle();

        // Allow monitor and scoreboard to finish processing.
        repeat (2)
            @(p_sequencer.cfg.apb_cfg.vif.mon_cb);

        // 3. Test UART RX
        `uvm_info("UART_SMOKE",
                  "Testing UART RX",
                  UVM_LOW)

        rx_seq = uart_send_seq::type_id::create("rx_seq");

        rx_seq.data = 8'hA5;
        rx_seq.inject_parity_error = 0;
        rx_seq.inject_frame_error  = 0;

        rx_seq.start(p_sequencer.uart_sqr);

        if (rx_seq.reset_abort)
            `uvm_fatal("UART_SMOKE", "RX frame aborted by reset")

        // 4. Wait for RX FIFO
        wait_rx_available();

        // 5. Read RXDATA through RAL
        p_sequencer.cfg.ral.rxdata.read(
            op_status,
            rx_value
        );

        if (op_status != UVM_IS_OK)
            `uvm_fatal("UART_SMOKE", "RXDATA read failed")

        // 6. Check received data
        if (rx_value[7:0] !== 8'hA5)
            `uvm_error("UART_SMOKE",
                $sformatf("RX data mismatch: expected=A5 actual=%02h",
                          rx_value[7:0]))

        if (rx_value[8] !== 1'b0)
            `uvm_error("UART_SMOKE",
                "Unexpected parity error")

        if (rx_value[9] !== 1'b0)
            `uvm_error("UART_SMOKE",
                "Unexpected frame error")

        `uvm_info("UART_SMOKE",
                  "UART smoke test completed",
                  UVM_LOW)

    endtask

endclass
