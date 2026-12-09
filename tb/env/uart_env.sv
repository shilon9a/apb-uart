class uart_env extends uvm_env;

    `uvm_component_utils(uart_env)

    // Environment configuration
    uart_env_cfg cfg;

    // Agents
    apb_agent  m_apb_agent;
    uart_agent m_uart_agent;

    // Virtual sequencer
    uart_virtual_sequencer m_vseqr;

    // Scoreboard
    uart_scoreboard m_scoreboard;

    // Register model transport and observation
    uart_reg_adapter   m_reg_adapter;
    uart_reg_predictor m_reg_predictor;

    // Coverage subscribers
    uart_apb_subscriber    m_apb_subscriber;
    uart_serial_subscriber m_uart_tx_subscriber;
    uart_serial_subscriber m_uart_rx_subscriber;

    function new(string name = "uart_env",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    // Build phase
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        // Get environment configuration
        if (!uvm_config_db#(uart_env_cfg)::get(
                this, "", "cfg", cfg))
            `uvm_fatal("UART_ENV", "Failed to get env config")

        if (cfg == null || cfg.apb_cfg == null || cfg.uart_cfg == null)
            `uvm_fatal("UART_ENV", "Invalid environment configuration")

        if (cfg.ral == null) begin
            cfg.ral = uart_reg_block::type_id::create("ral");

            cfg.ral.configure(null);
            cfg.ral.build();
        end

        m_reg_adapter =
            uart_reg_adapter::type_id::create("reg_adapter");

        m_reg_predictor =
            uart_reg_predictor::type_id::create("reg_predictor", this);

        // Pass configuration to APB Agent
        uvm_config_db#(apb_agent_cfg)::set(
            this, "apb_agent", "cfg", cfg.apb_cfg
        );

        // Pass configuration to UART Agent
        uvm_config_db#(uart_agent_cfg)::set(
            this, "uart_agent", "cfg", cfg.uart_cfg
        );

        // Create APB Agent
        m_apb_agent = apb_agent::type_id::create(
            "apb_agent", this
        );

        // Create UART Agent
        m_uart_agent = uart_agent::type_id::create(
            "uart_agent", this
        );

        // Create Virtual Sequencer
        m_vseqr = uart_virtual_sequencer::type_id::create(
            "virtual_sequencer", this
        );

        // Create Scoreboard
        if (cfg.en_scb) begin

            uvm_config_db#(uart_env_cfg)::set(
                this, "scoreboard", "cfg", cfg
            );

            m_scoreboard = uart_scoreboard::type_id::create(
                "scoreboard", this
            );

        end

        // Create Coverage Subscribers
        if (cfg.en_cov) begin

            m_apb_subscriber = uart_apb_subscriber::type_id::create(
                "apb_subscriber", this
            );

            m_uart_tx_subscriber =
                uart_serial_subscriber::type_id::create(
                    "uart_tx_subscriber", this
                );

            m_uart_rx_subscriber =
                uart_serial_subscriber::type_id::create(
                    "uart_rx_subscriber", this
                );

        end

    endfunction

    // Connect phase
    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);

        // Connect Virtual Sequencer to Agent Sequencers
        m_vseqr.cfg = cfg;

        if (cfg.apb_cfg.is_active == UVM_ACTIVE)
            m_vseqr.apb_sqr = m_apb_agent.sequencer;

        if (cfg.uart_cfg.is_active == UVM_ACTIVE)
            m_vseqr.uart_sqr = m_uart_agent.sequencer;

        // Mirror updates come from the APB monitor.
        cfg.ral.default_map.set_auto_predict(0);

        // Frontdoor accesses use the physical APB sequencer.
        if (cfg.apb_cfg.is_active == UVM_ACTIVE) begin
            cfg.ral.default_map.set_sequencer(
                    m_apb_agent.sequencer,
                    m_reg_adapter
            );
        end

        // Predictor observes completed APB transfers.
        m_reg_predictor.map     = cfg.ral.default_map;
        m_reg_predictor.adapter = m_reg_adapter;

        m_apb_agent.monitor.ap.connect(m_reg_predictor.bus_in);

        // Connect Monitors to Scoreboard
        if (cfg.en_scb) begin

            m_apb_agent.monitor.ap.connect(
                m_scoreboard.apb_obs_fifo.analysis_export
            );

            m_uart_agent.monitor.tx_ap.connect(
                m_scoreboard.tx_obs_fifo.analysis_export
            );

            m_uart_agent.monitor.rx_ap.connect(
                m_scoreboard.rx_obs_fifo.analysis_export
            );

        end

        // Connect Monitors to Coverage Subscribers
        if (cfg.en_cov) begin

            m_apb_agent.monitor.ap.connect(
                m_apb_subscriber.analysis_export
            );

            m_uart_agent.monitor.tx_ap.connect(
                m_uart_tx_subscriber.analysis_export
            );

            m_uart_agent.monitor.rx_ap.connect(
                m_uart_rx_subscriber.analysis_export
            );

        end

    endfunction

    virtual task run_phase(uvm_phase phase);

        super.run_phase(phase);

        forever begin
            wait (cfg.apb_cfg.vif.presetn === 1'b0);

            cfg.ral.reset("HARD");

            wait (cfg.apb_cfg.vif.presetn === 1'b1);
        end

    endtask

endclass
