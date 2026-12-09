class uart_base_vseq extends uvm_sequence;

    `uvm_object_utils(uart_base_vseq)

    `uvm_declare_p_sequencer(uart_virtual_sequencer)

    localparam int unsigned DEPTH = 16;

    function new(string name = "uart_base_vseq");
        super.new(name);
    endfunction

    // Configure UART through RAL
    task configure_uart(
        input bit tx_en,
        input bit rx_en,
        input bit parity_en,
        input bit odd_parity,
        input int unsigned baud_div
    );

        uvm_status_e op_status;
        uvm_reg_data_t ctrl_value;

        if (baud_div < 16 || baud_div > 65535)
            `uvm_fatal("UART_CFG", "Invalid baud_div")

        // Configure baud rate
        p_sequencer.cfg.ral.baud_div.write(
            op_status,
            baud_div
        );

        if (op_status != UVM_IS_OK)
            `uvm_fatal("UART_CFG", "Failed to configure baud_div")

        // Configure CTRL
        ctrl_value = '0;

        ctrl_value[0] = tx_en;
        ctrl_value[1] = rx_en;
        ctrl_value[2] = parity_en;
        ctrl_value[3] = odd_parity;

        p_sequencer.cfg.ral.ctrl.write(
            op_status,
            ctrl_value
        );

        if (op_status != UVM_IS_OK)
            `uvm_fatal("UART_CFG", "Failed to configure CTRL")

        // Synchronize UART agent configuration
        p_sequencer.cfg.uart_cfg.baud_div   = baud_div;
        p_sequencer.cfg.uart_cfg.parity_en  = parity_en;
        p_sequencer.cfg.uart_cfg.odd_parity = odd_parity;

        // Allow monitor and scoreboard to process configuration.
        repeat (2)
            @(p_sequencer.cfg.apb_cfg.vif.mon_cb);

    endtask

    // Wait until TX FIFO is empty and TX is idle.
    task wait_tx_idle();

        uvm_status_e op_status;
        uvm_reg_data_t status_value;

        for (int i = 0; i < 16; i++) begin

            p_sequencer.cfg.ral.status_reg.read(
                op_status,
                status_value
            );

            if (op_status != UVM_IS_OK)
                `uvm_fatal("UART_TX", "Failed to read STATUS")

            if (status_value[4] == 0 &&
                status_value[15:8] == 0)
                return;

            repeat (p_sequencer.cfg.uart_cfg.baud_div)
                @(p_sequencer.cfg.apb_cfg.vif.mon_cb);

        end

        `uvm_fatal("UART_TX", "TX timeout")

    endtask

    // Wait until RX FIFO contains at least one item.
    task wait_rx_available();

        uvm_status_e op_status;
        uvm_reg_data_t status_value;

        for (int i = 0; i < 8; i++) begin

            p_sequencer.cfg.ral.status_reg.read(
                op_status,
                status_value
            );

            if (op_status != UVM_IS_OK)
                `uvm_fatal("UART_RX", "Failed to read STATUS")

            if (status_value[23:16] != 0)
                return;

            repeat (2)
                @(p_sequencer.cfg.apb_cfg.vif.mon_cb);

        end

        `uvm_fatal("UART_RX", "RX timeout")

    endtask

    task check_bits(
        uvm_reg rg,
        uvm_reg_data_t mask,
        uvm_reg_data_t expected,
        int attempts = 1
    );
        uvm_status_e status;
        uvm_reg_data_t actual;
        uvm_reg_data_t masked_actual;

        repeat (attempts) begin
            rg.read(status, actual);

            if (status != UVM_IS_OK)
                `uvm_fatal("REG_CHECK", $sformatf("Read failed: %s", rg.get_name()))

            masked_actual = actual & mask;
            if (masked_actual === expected)
                return;
        end

        `uvm_fatal("REG_CHECK",
            $sformatf("%s mask=0x%0h expected=0x%0h actual=0x%0h",
                      rg.get_name(), mask, expected, actual))
    endtask

    virtual task body();
        `uvm_fatal("UART_VSEQ",
            "uart_base_vseq must be extended")
    endtask

endclass
