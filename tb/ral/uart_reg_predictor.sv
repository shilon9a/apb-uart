class uart_reg_predictor extends uvm_reg_predictor #(apb_item);

  `uvm_component_utils(uart_reg_predictor)

  function new(
      string name = "uart_reg_predictor",
      uvm_component parent = null);

    super.new(name, parent);
  endfunction


  virtual function void write(apb_item tr);

    apb_item       merged_tr;
    uvm_reg        target_reg;
    uvm_reg_data_t merged_value;

    if (tr == null) begin
      `uvm_fatal("RAL_PRED", "Received a null apb_item")
      return;
    end

    if (map == null || adapter == null) begin
      `uvm_fatal("RAL_PRED",
        "Predictor map or adapter is not configured")
      return;
    end

    // Failed transfers do not update this DUT's registers.
    if (tr.reset_abort || tr.slverr) begin
      return;
    end

    // Reject unknown read data before updating the mirror.
    if (!tr.write && $isunknown(tr.rdata)) begin
      `uvm_error("RAL_PRED_X",
        $sformatf("Unknown read data at address 0x%02h",
                  tr.addr))
      return;
    end

    // A write with no enabled bytes has no effect.
    if (tr.write && tr.strb == 4'b0000) begin
      return;
    end

    // BAUD_DIV: one 16-bit RW field at address 0x04.
    if (tr.write && tr.addr == 8'h04) begin

      target_reg = map.get_reg_by_offset(tr.addr, 1'b0);

      if (target_reg == null) begin
        `uvm_fatal("RAL_PRED",
          "BAUD_DIV is missing from the register map")
        return;
      end

      merged_value = target_reg.get_mirrored_value();

      for (int i = 0; i < 2; i++) begin
        if (tr.strb[i]) begin
          merged_value[8*i +: 8] = tr.wdata[8*i +: 8];
        end
      end

      merged_tr = apb_item::type_id::create("merged_tr");
      merged_tr.copy(tr);

      merged_tr.wdata = merged_value[31:0];
      merged_tr.strb  = 4'hf;

      super.write(merged_tr);
    end
    else begin
      super.write(tr);
    end

  endfunction

endclass
