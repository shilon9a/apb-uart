class uart_reg_block extends uvm_reg_block;

    `uvm_object_utils(uart_reg_block)

    rand uart_ctrl_reg       ctrl;
    rand uart_baud_div_reg   baud_div;
         uart_status_reg     status_reg;
    rand uart_txdata_reg     txdata;
         uart_rxdata_reg     rxdata;
         uart_fifo_ctrl_reg  fifo_ctrl;
         uart_intr_state_reg intr_state;
    rand uart_intr_en_reg    intr_en;

    function new(string name = "uart_reg_block");
        super.new(name, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();

        default_map = create_map(
            "default_map",
            0,
            4,
            UVM_LITTLE_ENDIAN,
            1
        );

        ctrl = uart_ctrl_reg::type_id::create("ctrl");
        ctrl.configure(this);
        ctrl.build();
        default_map.add_reg(ctrl, 'h00, "RW");

        baud_div = uart_baud_div_reg::type_id::create("baud_div");
        baud_div.configure(this);
        baud_div.build();
        default_map.add_reg(baud_div, 'h04, "RW");

        status_reg = uart_status_reg::type_id::create("status_reg");
        status_reg.configure(this);
        status_reg.build();
        default_map.add_reg(status_reg, 'h08, "RO");

        txdata = uart_txdata_reg::type_id::create("txdata");
        txdata.configure(this);
        txdata.build();
        default_map.add_reg(txdata, 'h0c, "WO");

        rxdata = uart_rxdata_reg::type_id::create("rxdata");
        rxdata.configure(this);
        rxdata.build();
        default_map.add_reg(rxdata, 'h10, "RO");

        fifo_ctrl = uart_fifo_ctrl_reg::type_id::create("fifo_ctrl");
        fifo_ctrl.configure(this);
        fifo_ctrl.build();
        default_map.add_reg(fifo_ctrl, 'h14, "RW");

        intr_state = uart_intr_state_reg::type_id::create("intr_state");
        intr_state.configure(this);
        intr_state.build();
        default_map.add_reg(intr_state, 'h18, "RW");

        intr_en = uart_intr_en_reg::type_id::create("intr_en");
        intr_en.configure(this);
        intr_en.build();
        default_map.add_reg(intr_en, 'h1c, "RW");

        // The APB monitor/predictor will update the mirror.
        default_map.set_auto_predict(0);

        lock_model();

        // Initialize the software model's desired and mirrored values.
        reset("HARD");

    endfunction

endclass
