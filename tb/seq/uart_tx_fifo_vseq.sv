class uart_tx_fifo_vseq extends uart_base_vseq;
  `uvm_object_utils(uart_tx_fifo_vseq)

  function new(string name = "uart_tx_fifo_vseq");
    super.new(name);
  endfunction

  task body();
    uart_reg_block ral;
    uvm_reg_data_t expected;
    uvm_reg_data_t tx_mask = 32'h0000_ff13;

    ral = p_sequencer.cfg.ral;

    // 沿用 Smoke 的 TX 配置，然后单独暂停 DUT 发送器。
    configure_uart(.tx_en(1'b1), .rx_en(1'b0),
                   .parity_en(1'b0), .odd_parity(1'b0),
                   .baud_div(16));
    write_expect(ral.ctrl, 0, UVM_IS_OK);
    check_bits(ral.status_reg, tx_mask, 32'h2);

    // 前 16 笔写必须成功。每写一个字节就核对一次水位。
    for (int i = 0; i < DEPTH; i++) begin
      write_expect(ral.txdata, 8'h40 + i, UVM_IS_OK);

      expected       = '0;
      expected[15:8] = i + 1;
      expected[0]    = (i + 1 == DEPTH);
      check_bits(ral.status_reg, tx_mask, expected);
    end

    // 第 17 笔写应被拒绝。expected 仍保存刚才的满状态。
    write_expect(ral.txdata, 8'hE0, UVM_NOT_OK);
    check_bits(ral.status_reg, tx_mask, expected);

    // 恢复发送，等待 FIFO 排空且最后一帧发送完毕。
    write_expect(ral.ctrl, 1, UVM_IS_OK);
    check_bits(ral.status_reg, tx_mask, 32'h2, 4096);
  endtask

  task write_expect(uvm_reg rg, uvm_reg_data_t value,
                    uvm_status_e expected_status);
    uvm_status_e status;

    rg.write(status, value, .path(UVM_FRONTDOOR));

    if (status != expected_status)
      `uvm_fatal("TX_FIFO",
        $sformatf("%s write 0x%0h: expected %s, got %s",
                  rg.get_name(), value,
                  expected_status.name(), status.name()))
  endtask
endclass
