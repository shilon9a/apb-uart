class uart_rx_mix_vseq extends uart_rx_fifo_vseq;
  `uvm_object_utils(uart_rx_mix_vseq)

  localparam int unsigned NUM_FRAMES = 32;

  function new(string name = "uart_rx_mix_vseq");
    super.new(name);
  endfunction

  task body();
    bit [7:0] pending[$];
    bit [7:0] payload;
    bit       do_send;
    int unsigned sent = 0;
    int unsigned level;

    configure_uart(.tx_en(1'b0), .rx_en(1'b1),
                   .parity_en(1'b0), .odd_parity(1'b0),
                   .baud_div(16));
    check_level(0);

    while (sent < NUM_FRAMES || pending.size() != 0) begin
      level = pending.size();

      if (!std::randomize(do_send, payload) with {
        if (level == 0)                      do_send == 1;
        if (level == DEPTH || sent == NUM_FRAMES) do_send == 0;
        do_send dist {1'b1 := 3, 1'b0 := 2};
      })
        `uvm_fatal("RX_MIX", "Failed to randomize RX operation")

      if (do_send) begin
        send_byte_on_rx(payload);
        pending.push_back(payload);
        sent++;
      end else begin
        payload = pending.pop_front();
        check_bits(p_sequencer.cfg.ral.rxdata, 32'h3ff, payload);
      end

      check_level(pending.size());
    end
  endtask
endclass
