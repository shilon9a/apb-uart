class uart_reg_adapter extends uvm_reg_adapter;

  `uvm_object_utils(uart_reg_adapter)

  function new(string name = "uart_reg_adapter");
    super.new(name);

    supports_byte_enable = 1;
    provides_responses   = 1;
  endfunction


  virtual function uvm_sequence_item reg2bus(
      const ref uvm_reg_bus_op rw);

    apb_item tr;

    if (rw.addr > 8'hff) begin
      `uvm_fatal("RAL_ADDR",
        $sformatf("Address 0x%0h exceeds 8-bit APB address",
                  rw.addr))
      return null;
    end

    tr = apb_item::type_id::create("tr");

    tr.addr  = rw.addr[7:0];
    tr.write = (rw.kind == UVM_WRITE);

    tr.wdata = tr.write ? rw.data[31:0]   : 32'b0;
    tr.strb  = tr.write ? rw.byte_en[3:0] : 4'b0;

    tr.rdata       = '0;
    tr.slverr      = 0;
    tr.reset_abort = 0;

    return tr;

  endfunction


  virtual function void bus2reg(
      uvm_sequence_item bus_item,
      ref uvm_reg_bus_op rw);

    apb_item tr;

    if (bus_item == null || !$cast(tr, bus_item)) begin
      `uvm_fatal("RAL_ITEM",
        "bus2reg requires a non-null apb_item")
      return;
    end

    rw.kind   = tr.write ? UVM_WRITE : UVM_READ;
    rw.addr   = tr.addr;
    rw.data   = tr.write ? tr.wdata : tr.rdata;
    rw.n_bits = 32;

    rw.byte_en      = '0;
    rw.byte_en[3:0] = tr.write ? tr.strb : 4'hf;

    if (tr.reset_abort || tr.slverr) begin
      rw.status = UVM_NOT_OK;
    end
    else if (!tr.write && $isunknown(tr.rdata)) begin
      rw.status = UVM_HAS_X;
    end
    else begin
      rw.status = UVM_IS_OK;
    end

  endfunction

endclass
