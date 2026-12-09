class uart_smoke_test extends uart_base_test;

    `uvm_component_utils(uart_smoke_test)

    function new(
        string name = "uart_smoke_test",
        uvm_component parent = null
    );
        super.new(name, parent);
    endfunction


    virtual task run_phase(uvm_phase phase);

        uart_smoke_vseq vseq;

        phase.raise_objection(this);

        wait_reset_done();

        vseq = uart_smoke_vseq::type_id::create("vseq");

        vseq.start(env.m_vseqr);

        // Let the final observed transactions finish processing.
        repeat (4)
            @(cfg.apb_cfg.vif.mon_cb);

        phase.drop_objection(this);

    endtask


    virtual function void check_phase(uvm_phase phase);

        super.check_phase(phase);

        if (env.m_scoreboard == null) begin
            `uvm_error("SMOKE_CHECK",
                "Scoreboard is required for this smoke test")
            return;
        end

        // This test sends exactly one TX byte and one RX byte.
        if (env.m_scoreboard.tx_compared != 1 ||
            env.m_scoreboard.rx_compared != 1) begin

            `uvm_error("SMOKE_CHECK",
                $sformatf(
                    "Expected TX/RX comparisons=1/1, actual=%0d/%0d",
                    env.m_scoreboard.tx_compared,
                    env.m_scoreboard.rx_compared
                ))
        end

        // All published monitor transactions should be consumed.
        if (env.m_scoreboard.apb_obs_fifo.used() != 0 ||
            env.m_scoreboard.tx_obs_fifo.used()  != 0 ||
            env.m_scoreboard.rx_obs_fifo.used()  != 0) begin

            `uvm_error("SMOKE_PENDING",
                "Monitor transactions remain unprocessed")
        end

    endfunction

endclass
