class uart_driver extends uvm_driver #(uart_item);

    `uvm_component_utils(uart_driver)

    uart_agent_cfg cfg;
    virtual uart_if vif;

    function new(string name = "uart_driver",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(uart_agent_cfg)::get(this, "", "cfg", cfg)
            || cfg == null)
            `uvm_fatal("UART_CFG", "uart_driver did not receive cfg")

        vif = cfg.vif;
        if (vif == null)
            `uvm_fatal("UART_VIF", "uart_driver received a null vif")
    endfunction

    task run_phase(uvm_phase phase);
        @(vif.drv_cb);
        vif.drv_cb.uart_rx_i <= 1'b1;

        forever begin
            seq_item_port.get_next_item(req);
            drive_frame(req);
            seq_item_port.item_done();
        end
    endtask

    task drive_frame(uart_item tr);
        bit [10:0] frame;
        bit parity_en, odd_parity;
        int unsigned baud_div, nbits;

        tr.reset_abort = 1'b0;

        do @(vif.drv_cb);
        while (vif.drv_cb.presetn !== 1'b1);

        // Snapshot the format once per frame.
        baud_div   = cfg.baud_div;
        parity_en  = cfg.parity_en;
        odd_parity = cfg.odd_parity;

        if (baud_div < 16 || baud_div > 65535)
            `uvm_fatal("UART_BAUD", $sformatf("Invalid baud_div=%0d",
                                              baud_div))

        frame      = '1;
        frame[0]   = 1'b0;
        frame[8:1] = tr.data;

        if (parity_en) begin
            frame[9] = (^tr.data) ^ odd_parity ^ tr.inject_parity_error;
            nbits = 11;
        end else begin
            nbits = 10;
        end

        frame[nbits-1] = !tr.inject_frame_error;

        for (int i = 0; i < nbits; i++) begin
            vif.drv_cb.uart_rx_i <= frame[i];

            repeat (baud_div) begin
                @(vif.drv_cb);

                if (vif.drv_cb.presetn !== 1'b1) begin
                    tr.reset_abort = 1'b1;
                    vif.drv_cb.uart_rx_i <= 1'b1;
                    return;
                end
            end
        end

        vif.drv_cb.uart_rx_i <= 1'b1;

        // Give the receiver a high interval after a bad stop bit.
        if (tr.inject_frame_error)
            repeat (baud_div) @(vif.drv_cb);
    endtask

endclass
