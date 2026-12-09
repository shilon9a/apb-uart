class uart_apb_subscriber extends uvm_subscriber #(apb_item);

    `uvm_component_utils(uart_apb_subscriber)

    covergroup apb_cg with function sample(
        bit [7:0] addr,
        bit is_write,
        bit [3:0] strb,
        bit slverr
    );

        option.per_instance = 1;

        // Register address coverage
        cp_addr: coverpoint addr {
            bins ctrl       = {8'h00};
            bins baud_div   = {8'h04};
            bins status     = {8'h08};
            bins txdata     = {8'h0c};
            bins rxdata     = {8'h10};
            bins fifo_ctrl  = {8'h14};
            bins intr_state = {8'h18};
            bins intr_en    = {8'h1c};
            bins other      = default;
        }

        // Read / Write coverage
        cp_rw: coverpoint is_write {
            bins read  = {0};
            bins write = {1};
        }

        // Byte strobe coverage
        cp_strb: coverpoint strb {
            bins no_strobe = {4'h0};
            bins byte0     = {4'h1};
            bins low_half  = {4'h3};
            bins all_bytes = {4'hf};
            bins other     = default;
        }

        // Bus error coverage
        cp_error: coverpoint slverr {
            bins success = {0};
            bins error   = {1};
        }

        // Address x Read/Write
        addr_rw_cross: cross cp_addr, cp_rw;

        // Address x Error
        addr_error_cross: cross cp_addr, cp_error;

    endgroup

    covergroup cg_rx_level with function sample(logic [7:0] count);
        option.per_instance = 1;

        cp_count: coverpoint count {
            bins level[] = {[0:16]};
        }
    endgroup

    covergroup cg_rx_flags with function sample(logic [1:0] flags);
        option.per_instance = 1;

        cp_flags: coverpoint flags {
            bins normal      = {2'b00};
            bins parity_only = {2'b01};
            bins frame_only  = {2'b10};
            bins both_errors = {2'b11};
        }
    endgroup

    function new(string name = "uart_apb_subscriber",
                 uvm_component parent = null);
        super.new(name, parent);

        apb_cg = new();
        cg_rx_level = new();
        cg_rx_flags = new();
    endfunction

    virtual function void write(apb_item t);
        if (t == null) begin
            `uvm_error("APB_COV", "Received null APB item")
            return;
        end

        apb_cg.sample(t.addr, t.write, t.strb, t.slverr);

        // Sample the RX result from a completed read.
        if ({t.write, t.slverr, t.reset_abort} === 3'b000) begin
            case (t.addr)
                8'h08: cg_rx_level.sample(t.rdata[23:16]);
                8'h10: cg_rx_flags.sample(t.rdata[9:8]);
                default: ;
            endcase
        end
    endfunction

    function void report_phase(uvm_phase phase);
        super.report_phase(phase);

        `uvm_info("UART_RX_COV",
            $sformatf("RX FIFO levels=%0.2f%%  RX frame flags=%0.2f%%",
                                cg_rx_level.get_inst_coverage(),
                                cg_rx_flags.get_inst_coverage()),
            UVM_LOW)
    endfunction

endclass
