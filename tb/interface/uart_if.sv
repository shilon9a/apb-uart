interface uart_if (
    input logic pclk,
    input logic presetn
);

    // UART serial signals
    logic uart_rx_i;
    logic uart_tx_o;

    // Interrupt
    logic irq_o;

    // Driver clocking block
    clocking drv_cb @(posedge pclk);
        default input #1step output #0;

        input presetn;

        output uart_rx_i;

        input uart_tx_o;
        input irq_o;
    endclocking

    // Monitor clocking block
    clocking mon_cb @(posedge pclk);
        default input #1step;

        input presetn;

        input uart_rx_i;
        input uart_tx_o;
        input irq_o;
    endclocking

endinterface
