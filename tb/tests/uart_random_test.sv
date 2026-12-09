class uart_random_test extends uart_base_test;

    `uvm_component_utils(uart_random_test)

    int unsigned frames_per_dir = 500;

    function new(
        string name = "uart_random_test",
        uvm_component parent = null
    );
        super.new(name, parent);
    endfunction

    virtual task run_phase(uvm_phase phase);

        uart_random_vseq seq;

        phase.raise_objection(this);

        wait_reset_done();

        void'($value$plusargs(
            "FRAMES_PER_DIR=%d",
            frames_per_dir
        ));

        if (frames_per_dir == 0)
            `uvm_fatal("RAND_COUNT", "Invalid frame count")

        seq = uart_random_vseq::type_id::create("seq");

        seq.frames_per_dir = frames_per_dir;

        seq.start(env.m_vseqr);

        repeat (4)
            @(cfg.apb_cfg.vif.mon_cb);

        phase.drop_objection(this);

    endtask

    virtual function void check_phase(uvm_phase phase);

        super.check_phase(phase);

        if (env.m_scoreboard.tx_compared != frames_per_dir ||
            env.m_scoreboard.rx_compared != frames_per_dir ||
            env.m_scoreboard.rx_overflow_expected != 0)

            `uvm_error("RAND_COUNT",
                $sformatf(
                    "Expected TX/RX=%0d/%0d, actual TX/RX=%0d/%0d",
                    frames_per_dir,
                    frames_per_dir,
                    env.m_scoreboard.tx_compared,
                    env.m_scoreboard.rx_compared
                ))

    endfunction

endclass
