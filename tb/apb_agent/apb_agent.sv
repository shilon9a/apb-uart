class apb_agent extends uvm_agent;

    `uvm_component_utils(apb_agent)

    // Configuration
    apb_agent_cfg cfg;

    // Components
    apb_sequencer sequencer;
    apb_driver    driver;
    apb_monitor   monitor;

    function new(string name = "apb_agent",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    // Build components
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        // Get configuration
        if (!uvm_config_db#(apb_agent_cfg)::get(
                this, "", "cfg", cfg))
            `uvm_fatal("APB_AGENT",
                       "Failed to get APB agent config")

        // Create Monitor
        uvm_config_db#(apb_agent_cfg)::set(
            this, "monitor", "cfg", cfg);

        monitor = apb_monitor::type_id::create(
            "monitor", this);

        // Create Driver and Sequencer in active mode
        if (cfg.is_active == UVM_ACTIVE) begin

            uvm_config_db#(apb_agent_cfg)::set(
                this, "driver", "cfg", cfg);

            sequencer = apb_sequencer::type_id::create(
                "sequencer", this);

            driver = apb_driver::type_id::create(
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
