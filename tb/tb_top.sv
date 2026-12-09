`include "uvm_macros.svh"

module tb_top;

    timeunit 1ns;
    timeprecision 1ps;

    import uvm_pkg::*;
    import uart_tb_pkg::*;

    logic pclk    = 1'b0;
    logic presetn = 1'b0;

    // 100 MHz clock
    always #5ns pclk = ~pclk;

    // Release reset on a falling edge.
    initial begin
        repeat (5)
            @(negedge pclk);

        presetn = 1'b1;
    end


    // Interfaces
    apb_if apb_vif (
        .pclk    (pclk),
        .presetn (presetn)
    );

    uart_if uart_vif (
        .pclk    (pclk),
        .presetn (presetn)
    );


    // DUT
    apb_uart #(
        .FIFO_DEPTH (16)
    ) dut (
        .pclk       (pclk),
        .presetn    (presetn),

        .psel       (apb_vif.psel),
        .penable    (apb_vif.penable),
        .pwrite     (apb_vif.pwrite),
        .paddr      (apb_vif.paddr),
        .pwdata     (apb_vif.pwdata),
        .pstrb      (apb_vif.pstrb),

        .prdata     (apb_vif.prdata),
        .pready     (apb_vif.pready),
        .pslverr    (apb_vif.pslverr),

        .uart_rx_i  (uart_vif.uart_rx_i),
        .uart_tx_o  (uart_vif.uart_tx_o),
        .irq_o      (uart_vif.irq_o)
    );


    // Publish interfaces before starting UVM.
    initial begin

        uvm_config_db#(virtual apb_if)::set(
            null,
            "uvm_test_top",
            "apb_vif",
            apb_vif
        );

        uvm_config_db#(virtual uart_if)::set(
            null,
            "uvm_test_top",
            "uart_vif",
            uart_vif
        );

        run_test();

    end


    // Watchdog for the full UART regression.
    initial begin
        #20ms;

        `uvm_fatal("TB_TIMEOUT",
            "UART simulation exceeded 20 ms")
    end

endmodule
