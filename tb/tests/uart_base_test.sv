class uart_base_test extends uvm_test;

    `uvm_component_utils(uart_base_test)

    uart_env_cfg cfg;
    uart_env     env;

    function new(
        string name = "uart_base_test",
        uvm_component parent = null
    );
        super.new(name, parent);
    endfunction


    virtual function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        cfg = uart_env_cfg::type_id::create("cfg");

        // Get interfaces published by tb_top.
        if (!uvm_config_db#(virtual apb_if)::get(
                this, "", "apb_vif", cfg.apb_cfg.vif)) begin
            `uvm_fatal("TEST_CFG", "Cannot get apb_vif")
        end

        if (!uvm_config_db#(virtual uart_if)::get(
                this, "", "uart_vif", cfg.uart_cfg.vif)) begin
            `uvm_fatal("TEST_CFG", "Cannot get uart_vif")
        end

        if (cfg.apb_cfg.vif == null ||
            cfg.uart_cfg.vif == null) begin
            `uvm_fatal("TEST_CFG", "Virtual interface is null")
        end

        // Enable both agents.
        cfg.apb_cfg.is_active  = UVM_ACTIVE;
        cfg.uart_cfg.is_active = UVM_ACTIVE;

        cfg.en_scb = 1;
        cfg.en_cov = 1;

        // Initial UART agent settings.
        cfg.uart_cfg.baud_div   = 16;
        cfg.uart_cfg.parity_en  = 0;
        cfg.uart_cfg.odd_parity = 0;

        // Pass the shared configuration to env.
        uvm_config_db#(uart_env_cfg)::set(
            this, "env", "cfg", cfg
        );

        env = uart_env::type_id::create("env", this);

    endfunction


    virtual function void end_of_elaboration_phase(
        uvm_phase phase
    );

        super.end_of_elaboration_phase(phase);

        uvm_top.print_topology();

    endfunction


    virtual task wait_reset_done();

        // Wait for reset release as sampled by the monitor clocking block.
        do begin
            @(cfg.apb_cfg.vif.mon_cb);
        end while (cfg.apb_cfg.vif.mon_cb.presetn !== 1'b1);

        repeat (2)
            @(cfg.apb_cfg.vif.mon_cb);

    endtask

endclass
