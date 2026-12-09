class uart_random_vseq extends uart_base_vseq;

    `uvm_object_utils(uart_random_vseq)

    int unsigned frames_per_dir;

    function new(string name = "uart_random_vseq");
        super.new(name);
    endfunction

    virtual task body();

        uart_random_cfg stim;
        uart_random_rx_seq rx_seq;
        uart_reg_block ral;

        int unsigned tx_sent = 0;
        int unsigned rx_sent = 0;

        uvm_reg_data_t expected;

        ral = p_sequencer.cfg.ral;

        stim = uart_random_cfg::type_id::create("stim");

        while (tx_sent < frames_per_dir ||
               rx_sent < frames_per_dir) begin

            // 1. Randomize the next batch.
            stim.tx_left = frames_per_dir - tx_sent;
            stim.rx_left = frames_per_dir - rx_sent;

            if (!stim.randomize())
                `uvm_fatal("RAND_CFG",
                           "Configuration randomization failed")

            // 2. Configure DUT through RAL.
            configure_uart(
                .tx_en(stim.tx_num != 0),
                .rx_en(stim.rx_num != 0),
                .parity_en(stim.parity_mode != 0),
                .odd_parity(stim.parity_mode == 2),
                .baud_div(stim.baud_div)
            );

            // 3. Prepare RX random sequence.
            rx_seq =
                uart_random_rx_seq::type_id::create("rx_seq");

            rx_seq.num_frames = stim.rx_num;
            rx_seq.gap_cycles = stim.gap_cycles;

            rx_seq.parity_enabled =
                (stim.parity_mode != 0);

            rx_seq.vif = p_sequencer.cfg.uart_cfg.vif;

            // 4. Run TX and RX concurrently.
            fork
                send_tx_batch(stim);

                begin
                    if (stim.rx_num != 0)
                        rx_seq.start(p_sequencer.uart_sqr);
                end
            join

            // 5. Wait until TX FIFO is empty and TX is idle.
            check_bits(
                ral.status_reg,
                32'h0000_ff13,
                32'h2,
                12000
            );

            // 6. Check RX FIFO level.
            expected = '0;
            expected[23:16] = stim.rx_num;
            expected[3] = (stim.rx_num == 0);
            expected[2] = (stim.rx_num == 16);

            check_bits(
                ral.status_reg,
                32'h00ff_000c,
                expected,
                8
            );

            // 7. Read and check all RX results.
            for (int i = 0; i < stim.rx_num; i++) begin

                check_bits(
                    ral.rxdata,
                    32'h3ff,
                    rx_seq.expected_q[i]
                );

            end

            // RX FIFO must be empty now.
            check_bits(
                ral.status_reg,
                32'h00ff_000c,
                32'h8
            );

            tx_sent += stim.tx_num;
            rx_sent += stim.rx_num;

        end

    endtask

    task send_tx_batch(uart_random_cfg stim);

        uvm_status_e status;

        for (int i = 0; i < stim.tx_num; i++) begin

            p_sequencer.cfg.ral.txdata.write(
                status,
                stim.tx_payload[i]
            );

            if (status != UVM_IS_OK)
                `uvm_fatal("RAND_TX",
                           "TXDATA write failed")

            repeat (stim.gap_cycles)
                @(p_sequencer.cfg.apb_cfg.vif.mon_cb);

        end

    endtask

endclass
