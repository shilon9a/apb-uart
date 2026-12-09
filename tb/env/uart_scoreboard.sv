class uart_scoreboard extends uvm_scoreboard;

    `uvm_component_utils(uart_scoreboard)

    localparam logic [7:0] A_CTRL      = 8'h00;
    localparam logic [7:0] A_TXDATA    = 8'h0c;
    localparam logic [7:0] A_RXDATA    = 8'h10;
    localparam logic [7:0] A_FIFO_CTRL = 8'h14;

    localparam int unsigned FIFO_DEPTH = 16;

    typedef struct packed {
        bit [7:0] data;
        bit parity_error;
        bit frame_error;
    } rx_exp_t;

    // Analysis FIFOs
    uvm_tlm_analysis_fifo #(apb_item) apb_obs_fifo;
    uvm_tlm_analysis_fifo #(uart_item) tx_obs_fifo;
    uvm_tlm_analysis_fifo #(uart_item) rx_obs_fifo;

    // Configuration
    uart_env_cfg cfg;

    // Reference model
    bit [3:0] ctrl_model;

    byte unsigned tx_expected_q[$];
    rx_exp_t rx_expected_q[$];

    // Statistics
    int unsigned tx_compared;
    int unsigned rx_compared;
    int unsigned tx_unexpected;
    int unsigned rx_unexpected;
    int unsigned rx_ignored;
    int unsigned rx_overflow_expected;

    function new(string name = "uart_scoreboard",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    // Build phase
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(uart_env_cfg)::get(
                this, "", "cfg", cfg))
            `uvm_fatal("UART_SCB", "Failed to get env config")

        if (cfg.apb_cfg == null || cfg.apb_cfg.vif == null)
            `uvm_fatal("UART_SCB", "APB virtual interface is null")

        apb_obs_fifo = new("apb_obs_fifo", this);
        tx_obs_fifo  = new("tx_obs_fifo", this);
        rx_obs_fifo  = new("rx_obs_fifo", this);

        ctrl_model = '0;

        tx_compared = 0;
        rx_compared = 0;
        tx_unexpected = 0;
        rx_unexpected = 0;
        rx_ignored = 0;
        rx_overflow_expected = 0;
    endfunction

    // Run phase
    task run_phase(uvm_phase phase);
        fork
            process_apb();
            process_uart_tx();
            process_uart_rx();
            reset_watcher();
        join
    endtask

    // Process APB transactions
    task process_apb();
        apb_item tr;
        rx_exp_t exp;

        forever begin
            apb_obs_fifo.get(tr);

            if (tr.reset_abort)
                continue;

            // Successful APB writes
            if (tr.write && !tr.slverr) begin

                case (tr.addr)

                    // CTRL register
                    A_CTRL: begin
                        if (tr.strb[0])
                            ctrl_model = tr.wdata[3:0];
                    end

                    // TXDATA register
                    A_TXDATA: begin
                        if (tr.strb[0])
                            tx_expected_q.push_back(tr.wdata[7:0]);
                    end

                    // FIFO control
                    A_FIFO_CTRL: begin
                        if (tr.strb[0] && tr.wdata[1])
                            rx_expected_q.delete();

                        if (tr.strb[0] && tr.wdata[0]) begin
                            `uvm_warning("UART_SCB",
                                "TX FIFO clear during pending traffic is not yet modeled")
                        end
                    end

                    default: ;
                endcase
            end

            // RXDATA read checking
            if (!tr.write && tr.addr == A_RXDATA) begin

                if (rx_expected_q.size() == 0) begin

                    // Empty FIFO read
                    if (!tr.slverr) begin
                        rx_unexpected++;

                        `uvm_error("UART_SCB",
                            "RXDATA read succeeded while reference FIFO is empty")
                    end
                    else if (tr.rdata[9:0] !== 10'b0) begin

                        `uvm_error("UART_SCB",
                            $sformatf("Empty RXDATA read returned %0h, expected 0",
                                      tr.rdata))
                    end

                end
                else begin

                    exp = rx_expected_q.pop_front();

                    if (tr.slverr) begin
                        rx_unexpected++;

                        `uvm_error("UART_SCB",
                            "RXDATA read failed while reference FIFO contains data")
                    end
                    else if (
                        tr.rdata[7:0] !== exp.data ||
                        tr.rdata[8]   !== exp.parity_error ||
                        tr.rdata[9]   !== exp.frame_error
                    ) begin

                        rx_unexpected++;

                        `uvm_error("UART_SCB",
                            $sformatf(
                                "RX mismatch: expected=%03h actual=%03h",
                                {exp.frame_error, exp.parity_error, exp.data},
                                tr.rdata[9:0]
                            ))
                    end
                    else begin
                        rx_compared++;

                        `uvm_info("UART_SCB",
                            $sformatf("RX PASS: data=%02h",
                                      exp.data),
                            UVM_HIGH)
                    end
                end
            end
        end
    endtask

    // Process UART TX observations
    task process_uart_tx();
        uart_item act;
        byte unsigned exp;

        forever begin
            tx_obs_fifo.get(act);

            if (tx_expected_q.size() == 0) begin
                tx_unexpected++;

                `uvm_error("UART_SCB",
                    $sformatf("Unexpected UART TX frame: %02h",
                              act.data))
            end
            else begin

                exp = tx_expected_q.pop_front();

                if (act.data !== exp ||
                    act.parity_error !== 1'b0 ||
                    act.frame_error !== 1'b0) begin

                    tx_unexpected++;

                    `uvm_error("UART_SCB",
                        $sformatf(
                            "TX mismatch: expected=%02h actual=%02h parity_err=%0b frame_err=%0b",
                            exp,
                            act.data,
                            act.parity_error,
                            act.frame_error
                        ))
                end
                else begin
                    tx_compared++;

                    `uvm_info("UART_SCB",
                        $sformatf("TX PASS: data=%02h", exp),
                        UVM_HIGH)
                end
            end
        end
    endtask

    // Process UART RX observations
    task process_uart_rx();
        uart_item act;
        rx_exp_t exp;

        forever begin
            rx_obs_fifo.get(act);

            // RX disabled: the external frame should be ignored.
            if (!ctrl_model[1]) begin
                rx_ignored++;
                continue;
            end

            // Model RX FIFO capacity.
            if (rx_expected_q.size() >= FIFO_DEPTH) begin
                rx_overflow_expected++;

                `uvm_info("UART_SCB",
                    "RX reference FIFO full, incoming frame is expected to overflow",
                    UVM_MEDIUM)
            end
            else begin
                exp.data         = act.data;
                exp.parity_error = act.parity_error;
                exp.frame_error  = act.frame_error;

                rx_expected_q.push_back(exp);
            end
        end
    endtask

    // Reset handling
    task reset_watcher();

        forever begin
            @(negedge cfg.apb_cfg.vif.presetn);

            ctrl_model = '0;

            tx_expected_q.delete();
            rx_expected_q.delete();

            `uvm_info("UART_SCB",
                "Reset detected, reference queues cleared",
                UVM_MEDIUM)
        end
    endtask

    // Check phase
    function void check_phase(uvm_phase phase);
        super.check_phase(phase);

        if (tx_expected_q.size() != 0) begin
            `uvm_error("UART_SCB",
                $sformatf("Unmatched TX expected items: %0d",
                          tx_expected_q.size()))
        end

        if (rx_expected_q.size() != 0) begin
            `uvm_error("UART_SCB",
                $sformatf("Unmatched RX expected items: %0d",
                          rx_expected_q.size()))
        end
    endfunction

    // Report phase
    function void report_phase(uvm_phase phase);
        super.report_phase(phase);

        `uvm_info("UART_SCB_SUMMARY",
            $sformatf(
                "TX compared=%0d TX errors=%0d RX compared=%0d RX errors=%0d RX ignored=%0d RX overflow expected=%0d",
                tx_compared,
                tx_unexpected,
                rx_compared,
                rx_unexpected,
                rx_ignored,
                rx_overflow_expected
            ),
            UVM_LOW)
    endfunction

endclass
