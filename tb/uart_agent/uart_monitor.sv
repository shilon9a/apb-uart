class uart_monitor extends uvm_monitor;

    `uvm_component_utils(uart_monitor)

    uart_agent_cfg cfg;
    virtual uart_if vif;

    uvm_analysis_port #(uart_item) tx_ap;
    uvm_analysis_port #(uart_item) rx_ap;

    typedef enum {
        WAIT_START,
        CHECK_START,
        GET_DATA,
        GET_PARITY,
        GET_STOP
    } rx_state_e;

    function new(string name = "uart_monitor",
                 uvm_component parent = null);
        super.new(name, parent);

        tx_ap = new("tx_ap", this);
        rx_ap = new("rx_ap", this);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(uart_agent_cfg)::get(this, "", "cfg", cfg)
            || cfg == null)
            `uvm_fatal("UART_CFG", "uart_monitor did not receive cfg")

        vif = cfg.vif;
        if (vif == null)
            `uvm_fatal("UART_VIF", "uart_monitor received a null vif")
    endfunction

    task run_phase(uvm_phase phase);
        fork
            collect_line(1'b1, tx_ap);
            collect_line(1'b0, rx_ap);
        join
    endtask

    task collect_line(bit is_tx, uvm_analysis_port #(uart_item) out_ap);
        rx_state_e state;
        uart_item tr;

        logic prev_pin, pin_value;
        int unsigned baud_div, ticks_left, bit_index;
        bit parity_en, odd_parity;
        bit expected_parity;

        state = WAIT_START;
        prev_pin = 1'bx;

        forever begin
            @(vif.mon_cb);

            if (is_tx)
                pin_value = vif.mon_cb.uart_tx_o;
            else
                pin_value = vif.mon_cb.uart_rx_i;

            if (vif.mon_cb.presetn !== 1'b1) begin
                state = WAIT_START;
                prev_pin = pin_value;
                continue;
            end

            if ($isunknown(pin_value))
                `uvm_fatal("UART_X", $sformatf("X/Z on UART %s",
                                              is_tx ? "TX" : "RX"))

            if (state == WAIT_START) begin
                if (prev_pin === 1'b1 && pin_value == 1'b0) begin
                    // Snapshot the format at the start of this frame.
                    baud_div   = cfg.baud_div;
                    parity_en  = cfg.parity_en;
                    odd_parity = cfg.odd_parity;

                    if (baud_div < 16 || baud_div > 65535)
                        `uvm_fatal("UART_BAUD",
                                   $sformatf("Invalid baud_div=%0d", baud_div))

                    ticks_left = baud_div / 2;
                    state = CHECK_START;
                end

            end else if (ticks_left > 1) begin
                ticks_left--;

            end else begin
                // From this sampling point to the next: one full bit.
                ticks_left = baud_div;

                case (state)
                    CHECK_START: begin
                        if (pin_value == 1'b1) begin
                            state = WAIT_START;
                        end else begin
                            tr = uart_item::type_id::create("tr");
                            bit_index = 0;
                            state = GET_DATA;
                        end
                    end

                    GET_DATA: begin
                        tr.data[bit_index] = pin_value;

                        if (bit_index == 7) begin
                            if (parity_en)
                                state = GET_PARITY;
                            else
                                state = GET_STOP;
                        end else begin
                            bit_index++;
                        end
                    end

                    GET_PARITY: begin
                        expected_parity = (^tr.data) ^ odd_parity;
                        tr.parity_error = (pin_value != expected_parity);
                        state = GET_STOP;
                    end

                    GET_STOP: begin
                        tr.frame_error = (pin_value == 1'b0);
                        out_ap.write(tr);
                        state = WAIT_START;
                    end
                endcase
            end

            prev_pin = pin_value;
        end
    endtask

endclass
