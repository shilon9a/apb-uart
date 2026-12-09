class uart_ctrl_reg extends uvm_reg;

    `uvm_object_utils(uart_ctrl_reg)

    rand uvm_reg_field tx_en;
    rand uvm_reg_field rx_en;
    rand uvm_reg_field parity_en;
    rand uvm_reg_field odd_parity;

    function new(string name = "uart_ctrl_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();

        tx_en = uvm_reg_field::type_id::create("tx_en");
        tx_en.configure(this, 1, 0, "RW", 0, 0, 1, 1, 0);

        rx_en = uvm_reg_field::type_id::create("rx_en");
        rx_en.configure(this, 1, 1, "RW", 0, 0, 1, 1, 0);

        parity_en = uvm_reg_field::type_id::create("parity_en");
        parity_en.configure(this, 1, 2, "RW", 0, 0, 1, 1, 0);

        odd_parity = uvm_reg_field::type_id::create("odd_parity");
        odd_parity.configure(this, 1, 3, "RW", 0, 0, 1, 1, 0);

    endfunction

endclass

class uart_baud_div_reg extends uvm_reg;

    `uvm_object_utils(uart_baud_div_reg)

    rand uvm_reg_field divisor;

    function new(string name = "uart_baud_div_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();

        divisor = uvm_reg_field::type_id::create("divisor");

        divisor.configure(
            this, 16, 0, "RW", 0, 16'h0010, 1, 1, 0
        );

    endfunction

endclass

class uart_status_reg extends uvm_reg;

    `uvm_object_utils(uart_status_reg)

    uvm_reg_field tx_full;
    uvm_reg_field tx_empty;
    uvm_reg_field rx_full;
    uvm_reg_field rx_empty;
    uvm_reg_field tx_busy;
    uvm_reg_field rx_busy;
    uvm_reg_field tx_count;
    uvm_reg_field rx_count;

    function new(string name = "uart_status_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();

        tx_full = uvm_reg_field::type_id::create("tx_full");
        tx_full.configure(this, 1, 0, "RO", 1, 0, 1, 0, 0);

        tx_empty = uvm_reg_field::type_id::create("tx_empty");
        tx_empty.configure(this, 1, 1, "RO", 1, 1, 1, 0, 0);

        rx_full = uvm_reg_field::type_id::create("rx_full");
        rx_full.configure(this, 1, 2, "RO", 1, 0, 1, 0, 0);

        rx_empty = uvm_reg_field::type_id::create("rx_empty");
        rx_empty.configure(this, 1, 3, "RO", 1, 1, 1, 0, 0);

        tx_busy = uvm_reg_field::type_id::create("tx_busy");
        tx_busy.configure(this, 1, 4, "RO", 1, 0, 1, 0, 0);

        rx_busy = uvm_reg_field::type_id::create("rx_busy");
        rx_busy.configure(this, 1, 5, "RO", 1, 0, 1, 0, 0);

        tx_count = uvm_reg_field::type_id::create("tx_count");
        tx_count.configure(this, 8, 8, "RO", 1, 0, 1, 0, 0);

        rx_count = uvm_reg_field::type_id::create("rx_count");
        rx_count.configure(this, 8, 16, "RO", 1, 0, 1, 0, 0);

        tx_full.set_compare(UVM_NO_CHECK);
        tx_empty.set_compare(UVM_NO_CHECK);
        rx_full.set_compare(UVM_NO_CHECK);
        rx_empty.set_compare(UVM_NO_CHECK);
        tx_busy.set_compare(UVM_NO_CHECK);
        rx_busy.set_compare(UVM_NO_CHECK);
        tx_count.set_compare(UVM_NO_CHECK);
        rx_count.set_compare(UVM_NO_CHECK);

    endfunction

endclass

class uart_txdata_reg extends uvm_reg;

    `uvm_object_utils(uart_txdata_reg)

    rand uvm_reg_field data;

    function new(string name = "uart_txdata_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();

        data = uvm_reg_field::type_id::create("data");
        data.configure(this, 8, 0, "WO", 0, 0, 0, 1, 0);

        data.set_compare(UVM_NO_CHECK);

    endfunction

endclass

class uart_rxdata_reg extends uvm_reg;

    `uvm_object_utils(uart_rxdata_reg)

    uvm_reg_field data;
    uvm_reg_field parity_error;
    uvm_reg_field frame_error;

    function new(string name = "uart_rxdata_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();

        data = uvm_reg_field::type_id::create("data");
        data.configure(this, 8, 0, "RO", 1, 0, 0, 0, 0);

        parity_error = uvm_reg_field::type_id::create("parity_error");
        parity_error.configure(this, 1, 8, "RO", 1, 0, 0, 0, 0);

        frame_error = uvm_reg_field::type_id::create("frame_error");
        frame_error.configure(this, 1, 9, "RO", 1, 0, 0, 0, 0);

        data.set_compare(UVM_NO_CHECK);
        parity_error.set_compare(UVM_NO_CHECK);
        frame_error.set_compare(UVM_NO_CHECK);

    endfunction

endclass

class uart_fifo_ctrl_reg extends uvm_reg;

    `uvm_object_utils(uart_fifo_ctrl_reg)

    uvm_reg_field tx_clear;
    uvm_reg_field rx_clear;

    function new(string name = "uart_fifo_ctrl_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();

        // Hardware command bits read as zero.
        // Use explicit register write() to issue each command.
        // W1C keeps the RAL mirror at zero.

        tx_clear = uvm_reg_field::type_id::create("tx_clear");
        tx_clear.configure(this, 1, 0, "W1C", 0, 0, 1, 0, 0);

        rx_clear = uvm_reg_field::type_id::create("rx_clear");
        rx_clear.configure(this, 1, 1, "W1C", 0, 0, 1, 0, 0);

    endfunction

endclass

class uart_intr_state_reg extends uvm_reg;

    `uvm_object_utils(uart_intr_state_reg)

    uvm_reg_field tx_done;
    uvm_reg_field rx_done;
    uvm_reg_field rx_overflow;
    uvm_reg_field rx_parity_err;
    uvm_reg_field rx_frame_err;

    function new(string name = "uart_intr_state_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();

        tx_done = uvm_reg_field::type_id::create("tx_done");
        tx_done.configure(this, 1, 0, "W1C", 1, 0, 1, 0, 0);

        rx_done = uvm_reg_field::type_id::create("rx_done");
        rx_done.configure(this, 1, 1, "W1C", 1, 0, 1, 0, 0);

        rx_overflow = uvm_reg_field::type_id::create("rx_overflow");
        rx_overflow.configure(this, 1, 2, "W1C", 1, 0, 1, 0, 0);

        rx_parity_err = uvm_reg_field::type_id::create("rx_parity_err");
        rx_parity_err.configure(this, 1, 3, "W1C", 1, 0, 1, 0, 0);

        rx_frame_err = uvm_reg_field::type_id::create("rx_frame_err");
        rx_frame_err.configure(this, 1, 4, "W1C", 1, 0, 1, 0, 0);

        tx_done.set_compare(UVM_NO_CHECK);
        rx_done.set_compare(UVM_NO_CHECK);
        rx_overflow.set_compare(UVM_NO_CHECK);
        rx_parity_err.set_compare(UVM_NO_CHECK);
        rx_frame_err.set_compare(UVM_NO_CHECK);

    endfunction

endclass

class uart_intr_en_reg extends uvm_reg;

    `uvm_object_utils(uart_intr_en_reg)

    rand uvm_reg_field tx_done;
    rand uvm_reg_field rx_done;
    rand uvm_reg_field rx_overflow;
    rand uvm_reg_field rx_parity_err;
    rand uvm_reg_field rx_frame_err;

    function new(string name = "uart_intr_en_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();

        tx_done = uvm_reg_field::type_id::create("tx_done");
        tx_done.configure(this, 1, 0, "RW", 0, 0, 1, 1, 0);

        rx_done = uvm_reg_field::type_id::create("rx_done");
        rx_done.configure(this, 1, 1, "RW", 0, 0, 1, 1, 0);

        rx_overflow = uvm_reg_field::type_id::create("rx_overflow");
        rx_overflow.configure(this, 1, 2, "RW", 0, 0, 1, 1, 0);

        rx_parity_err = uvm_reg_field::type_id::create("rx_parity_err");
        rx_parity_err.configure(this, 1, 3, "RW", 0, 0, 1, 1, 0);

        rx_frame_err = uvm_reg_field::type_id::create("rx_frame_err");
        rx_frame_err.configure(this, 1, 4, "RW", 0, 0, 1, 1, 0);

    endfunction

endclass
