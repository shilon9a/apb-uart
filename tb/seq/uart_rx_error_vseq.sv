class uart_rx_error_vseq extends uart_base_vseq;
  `uvm_object_utils(uart_rx_error_vseq)

  function new(string name = "uart_rx_error_vseq");
    super.new(name);
  endfunction

  task body();
    for (int odd = 0; odd < 2; odd++) begin
      configure_uart(.tx_en(1'b0), .rx_en(1'b1),
                     .parity_en(1'b1), .odd_parity(odd[0]),
                     .baud_div(16));

      // errors[1] 控制帧错误，errors[0] 控制校验错误
      for (int errors = 0; errors < 4; errors++) begin
        send_and_check(odd[0], errors[1:0], 1'b0);
        send_and_check(odd[0], errors[1:0], 1'b1);
      end
    end
  endtask

  task send_and_check(bit odd, bit [1:0] errors, bit payload_xor);
    uart_send_seq   frame;
    bit [7:0]       payload;
    bit [9:0]       expected;
    uvm_status_e    status;
    uvm_reg_data_t  actual;

    if (!std::randomize(payload) with { (^payload) == payload_xor; })
      `uvm_fatal("RX_RAND", "Failed to randomize UART payload")

    expected = {errors, payload};

    frame = uart_send_seq::type_id::create("frame");
    frame.data                = payload;
    frame.inject_parity_error = errors[0];
    frame.inject_frame_error  = errors[1];
    frame.start(p_sequencer.uart_sqr, this);

    if (frame.reset_abort)
      `uvm_fatal("RX_RESET", "Reset interrupted the UART frame")

    wait_rx_available();
    p_sequencer.cfg.ral.rxdata.read(status, actual);

    if (status != UVM_IS_OK)
      `uvm_fatal("RX_READ", "APB read of RXDATA failed")

    if (actual[9:0] !== expected)
      `uvm_error("RX_FLAGS",
        $sformatf("odd=%0b data=0x%02h exp_fe_pe=%02b got_fe_pe=%02b got_data=0x%02h",
                  odd, payload, errors, actual[9:8], actual[7:0]))
  endtask
endclass
