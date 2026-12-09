class uart_tx_fifo_test extends uart_base_test;
  `uvm_component_utils(uart_tx_fifo_test)

  function new(string name = "uart_tx_fifo_test",
               uvm_component parent = null);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    uart_tx_fifo_vseq seq;

    phase.raise_objection(this);
    wait_reset_done();

    seq = uart_tx_fifo_vseq::type_id::create("seq");
    seq.start(env.m_vseqr);

    repeat (4) @(cfg.apb_cfg.vif.mon_cb);
    phase.drop_objection(this);
  endtask

  function void check_phase(uvm_phase phase);
    super.check_phase(phase);

    if (env.m_scoreboard.tx_compared != 16 ||
        env.m_scoreboard.rx_compared != 0) begin
      `uvm_error("TX_COUNT",
        $sformatf("Expected TX=16 RX=0, got TX=%0d RX=%0d",
                  env.m_scoreboard.tx_compared,
                  env.m_scoreboard.rx_compared))
    end
  endfunction
endclass
