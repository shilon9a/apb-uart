class uart_agent_cfg extends uvm_object;

    // Virtual interface
    virtual uart_if vif;

    // Agent active/passive mode
    uvm_active_passive_enum is_active = UVM_ACTIVE;

    // UART configuration
    int unsigned baud_div = 16;
    bit parity_en  = 1'b0;
    bit odd_parity = 1'b0;

    `uvm_object_utils_begin(uart_agent_cfg)
        `uvm_field_enum(uvm_active_passive_enum,
                        is_active, UVM_ALL_ON)
        `uvm_field_int(baud_div,   UVM_ALL_ON)
        `uvm_field_int(parity_en,  UVM_ALL_ON)
        `uvm_field_int(odd_parity, UVM_ALL_ON)
    `uvm_object_utils_end

    function new(string name = "uart_agent_cfg");
        super.new(name);
    endfunction

endclass
