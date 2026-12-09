class apb_item extends uvm_sequence_item;

    // Request fields
    rand bit [7:0]  addr;
    rand bit        write;
    rand bit [31:0] wdata;
    rand bit [3:0]  strb;

    // Response fields
    logic [31:0] rdata;
    bit          slverr;
    bit          reset_abort = 1'b0;

    `uvm_object_utils_begin(apb_item)
        `uvm_field_int(addr,   UVM_ALL_ON)
        `uvm_field_int(write,  UVM_ALL_ON)
        `uvm_field_int(wdata,  UVM_ALL_ON)
        `uvm_field_int(strb,   UVM_ALL_ON)
        `uvm_field_int(rdata,  UVM_ALL_ON)
        `uvm_field_int(slverr, UVM_ALL_ON)
        `uvm_field_int(reset_abort, UVM_ALL_ON)
    `uvm_object_utils_end

    function new(string name = "apb_item");
        super.new(name);
    endfunction

endclass
