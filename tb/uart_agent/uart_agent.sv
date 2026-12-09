class uart_agent extends uvm_agent;

    `uvm_component_utils(uart_agent)

    // Configuration
    uart_agent_cfg cfg;

    // Components
    uart_sequencer sequencer;
    uart_driver    driver;
    uart_monitor   monitor;

    function new(string name = "uart_agent",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    // Build components
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        // Get configuration
        if (!uvm_config_db#(uart_agent_cfg)::get(
                this, "", "cfg", cfg))
            `uvm_fatal("UART_AGENT",
                       "Failed to get UART agent config")

        // Create Monitor
        uvm_config_db#(uart_agent_cfg)::set(
            this, "monitor", "cfg", cfg);

        monitor = uart_monitor::type_id::create(
            "monitor", this);

        // Create Driver and Sequencer in active mode
        if (cfg.is_active == UVM_ACTIVE) begin

            uvm_config_db#(uart_agent_cfg)::set(
                this, "driver", "cfg", cfg);

            sequencer = uart_sequencer::type_id::create(
                "sequencer", this);

            driver = uart_driver::type_id::create(
                "driver", this);

        end

    endfunction

    // Connect Driver and Sequencer
    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);

        if (cfg.is_active == UVM_ACTIVE) begin
            driver.seq_item_port.connect(
                sequencer.seq_item_export
            );
        end

    endfunction

endclass
