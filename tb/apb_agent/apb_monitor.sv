class apb_monitor extends uvm_monitor;

    `uvm_component_utils(apb_monitor)

    apb_agent_cfg cfg;
    virtual apb_if vif;

    uvm_analysis_port #(apb_item) ap;

    function new(string name = "apb_monitor",
                 uvm_component parent = null);
        super.new(name, parent);
        ap = new("ap", this);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(apb_agent_cfg)::get(this, "", "cfg", cfg)
            || cfg == null)
            `uvm_fatal("APB_CFG", "apb_monitor did not receive cfg")

        vif = cfg.vif;
        if (vif == null)
            `uvm_fatal("APB_VIF", "apb_monitor received a null vif")
    endfunction

    task run_phase(uvm_phase phase);
        apb_item tr;

        forever begin
            @(vif.mon_cb);

            if (vif.mon_cb.presetn !== 1'b1)
                continue;

            if ($isunknown(vif.mon_cb.psel))
                `uvm_fatal("APB_X", "PSEL is X/Z")
            if (!vif.mon_cb.psel)
                continue;

            if ($isunknown(vif.mon_cb.penable))
                `uvm_fatal("APB_X", "PENABLE is X/Z while selected")
            if (!vif.mon_cb.penable)
                continue;

            if ($isunknown(vif.mon_cb.pready))
                `uvm_fatal("APB_X", "PREADY is X/Z during ACCESS")
            if (!vif.mon_cb.pready)
                continue;

            // PSEL, PENABLE and PREADY were all sampled high.
            if ($isunknown({vif.mon_cb.paddr,  vif.mon_cb.pwrite,
                            vif.mon_cb.pstrb,  vif.mon_cb.pslverr}))
                `uvm_fatal("APB_X", "Unknown control at APB completion")

            tr = apb_item::type_id::create("tr");

            tr.addr   = vif.mon_cb.paddr;
            tr.write  = vif.mon_cb.pwrite;
            tr.strb   = vif.mon_cb.pstrb;
            tr.slverr = vif.mon_cb.pslverr;

            if (tr.write) begin
                tr.wdata = '0;

                for (int i = 0; i < 4; i++) begin
                    if (tr.strb[i]) begin
                        if ($isunknown(vif.mon_cb.pwdata[8*i +: 8]))
                            `uvm_fatal("APB_X", "Unknown active write byte")

                        tr.wdata[8*i +: 8] = vif.mon_cb.pwdata[8*i +: 8];
                    end
                end
            end else begin
                tr.rdata = vif.mon_cb.prdata;

                if (tr.strb != 4'b0000)
                    `uvm_error("APB_STRB", "PSTRB must be zero on a read")

                if (!tr.slverr && $isunknown(tr.rdata))
                    `uvm_fatal("APB_X", "Unknown data on successful read")
            end

            ap.write(tr);
        end
    endtask

endclass
