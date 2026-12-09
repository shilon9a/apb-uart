class uart_rx_fifo_vseq extends uart_base_vseq;
  `uvm_object_utils(uart_rx_fifo_vseq)

  function new(string name = "uart_rx_fifo_vseq");
    super.new(name);
  endfunction

  task body();
    uvm_status_e status;

    configure_uart(.tx_en(1'b0), .rx_en(1'b1),
                   .parity_en(1'b0), .odd_parity(1'b0),
                   .baud_div(16));

    check_level(0);

    // ① 逐帧填满。只读 STATUS，不读 RXDATA。
    for (int i = 0; i < DEPTH; i++) begin
      send_byte_on_rx(8'h40 + i);
      check_level(i + 1);
    end
    check_bits(p_sequencer.cfg.ral.intr_state, 32'h4, 32'h0);

    // ② 再发一帧。等待溢出位置位，确认 DUT 已处理这帧。
    send_byte_on_rx(8'hE0);
    check_bits(p_sequencer.cfg.ral.intr_state, 32'h4, 32'h4, 16);
    check_level(DEPTH);

    // ③ 每读一次 RXDATA 弹出一个字节，同时检查顺序和数量。
    for (int i = 0; i < DEPTH; i++) begin
      check_bits(p_sequencer.cfg.ral.rxdata, 32'h3ff, 8'h40 + i);
      check_level(DEPTH - i - 1);
    end

    // ④ 读空以后，溢出位应保持置位，直到软件写 1 清除。
    check_bits(p_sequencer.cfg.ral.intr_state, 32'h4, 32'h4);
    p_sequencer.cfg.ral.intr_state.write(status, 32'h4);
    if (status != UVM_IS_OK)
      `uvm_fatal("RX_FIFO", "Failed to clear RX overflow")
    check_bits(p_sequencer.cfg.ral.intr_state, 32'h4, 32'h0);
  endtask

  task send_byte_on_rx(bit [7:0] data);
    uart_send_seq frame;

    frame = uart_send_seq::type_id::create("frame");
    frame.data                = data;
    frame.inject_parity_error = 0;
    frame.inject_frame_error  = 0;
    frame.start(p_sequencer.uart_sqr, this);

    if (frame.reset_abort)
      `uvm_fatal("RX_FIFO", "Reset interrupted the UART frame")
  endtask

  task check_level(int unsigned count);
    uvm_reg_data_t expected;

    expected        = '0;
    expected[23:16] = count[7:0];       // RX_COUNT
    expected[3]     = (count == 0);     // RX_EMPTY
    expected[2]     = (count == DEPTH); // RX_FULL

    check_bits(p_sequencer.cfg.ral.status_reg, 32'h00ff_000c, expected, 8);
  endtask
endclass
