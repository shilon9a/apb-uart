class uart_env_cfg extends uvm_object;

    `uvm_object_utils_begin(uart_env_cfg)
        `uvm_field_object(apb_cfg,  UVM_ALL_ON)
        `uvm_field_object(uart_cfg, UVM_ALL_ON)
        `uvm_field_int(en_scb,      UVM_ALL_ON)
        `uvm_field_int(en_cov,      UVM_ALL_ON)
    `uvm_object_utils_end

    // Agent configurations
    apb_agent_cfg  apb_cfg;
    uart_agent_cfg uart_cfg;

    uart_reg_block ral;

    // Environment controls
    bit en_scb = 1'b1;
    bit en_cov = 1'b1;

    function new(string name = "uart_env_cfg");
        super.new(name);

        apb_cfg = apb_agent_cfg::type_id::create("apb_cfg");
        uart_cfg = uart_agent_cfg::type_id::create("uart_cfg");

        apb_cfg.is_active = UVM_ACTIVE;
        uart_cfg.is_active = UVM_ACTIVE;
    endfunction

endclass
