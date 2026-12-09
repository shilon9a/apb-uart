class apb_driver extends uvm_driver #(apb_item);

    `uvm_component_utils(apb_driver)

    apb_agent_cfg cfg;
    virtual apb_if vif;

    function new(string name = "apb_driver",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(apb_agent_cfg)::get(this, "", "cfg", cfg)
            || cfg == null)
            `uvm_fatal("APB_CFG", "apb_driver did not receive cfg")

        vif = cfg.vif;
        if (vif == null)
            `uvm_fatal("APB_VIF", "apb_driver received a null vif")
    endfunction

    task drive_idle();
        vif.drv_cb.psel    <= 1'b0;
        vif.drv_cb.penable <= 1'b0;
        vif.drv_cb.pwrite  <= 1'b0;
        vif.drv_cb.paddr   <= '0;
        vif.drv_cb.pwdata  <= '0;
        vif.drv_cb.pstrb   <= '0;
    endtask

    task run_phase(uvm_phase phase);
        @(vif.drv_cb);
        drive_idle();

        forever begin
            seq_item_port.get_next_item(req);

            rsp = apb_item::type_id::create("rsp");
            rsp.copy(req);
            rsp.set_id_info(req);

            drive_one(rsp);
            drive_idle();

            seq_item_port.item_done(rsp);
        end
    endtask

    task drive_one(apb_item tr);
        tr.rdata       = '0;
        tr.slverr      = 1'b0;
        tr.reset_abort = 1'b0;

        // Align the start of SETUP to a clocking event.
        do @(vif.drv_cb);
        while (vif.drv_cb.presetn !== 1'b1);

        // SETUP
        vif.drv_cb.psel    <= 1'b1;
        vif.drv_cb.penable <= 1'b0;
        vif.drv_cb.paddr   <= tr.addr;
        vif.drv_cb.pwrite  <= tr.write;
        vif.drv_cb.pwdata  <= tr.write ? tr.wdata : '0;
        vif.drv_cb.pstrb   <= tr.write ? tr.strb  : '0;

        @(vif.drv_cb);
        if (vif.drv_cb.presetn !== 1'b1) begin
            tr.reset_abort = 1'b1;
            return;
        end

        // ACCESS
        vif.drv_cb.penable <= 1'b1;

        do begin
            @(vif.drv_cb);

            if (vif.drv_cb.presetn !== 1'b1) begin
                tr.reset_abort = 1'b1;
                return;
            end

            if ($isunknown(vif.drv_cb.pready))
                `uvm_fatal("APB_X", "PREADY is X/Z during ACCESS")

        end while (vif.drv_cb.pready == 1'b0);

        // This is the completion edge.
        if ($isunknown(vif.drv_cb.pslverr))
            `uvm_fatal("APB_X", "PSLVERR is X/Z at completion")

        tr.slverr = vif.drv_cb.pslverr;

        if (!tr.write && !tr.slverr) begin
            if ($isunknown(vif.drv_cb.prdata))
                `uvm_fatal("APB_X", "PRDATA is X/Z on a successful read")

            tr.rdata = vif.drv_cb.prdata;
        end
    endtask

endclass
