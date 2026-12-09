module uart_tx_fifo_sva (
  input logic pclk,
  input logic prstn,
  input logic full_write,
  input logic slverr
);

  ap_full_write_error: assert property (
    @(posedge pclk) disable iff (!prstn)
      full_write |-> slverr
  ) else
    uvm_pkg::uvm_report_error("TX_FIFO_SVA",
                              "TX FIFO full write completed without PSLVERR");

  cp_full_write: cover property (
    @(posedge pclk) disable iff (!prstn)
      full_write
  );

endmodule

bind apb_uart uart_tx_fifo_sva u_tx_fifo_sva (
  .pclk       (pclk),
  .prstn      (presetn),
  .slverr     (pslverr),
  .full_write (psel && penable && pready && pwrite &&
               (paddr == 8'h0c) && pstrb[0] &&
               tx_full && !ctrl_q[0])
);
