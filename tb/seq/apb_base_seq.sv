class apb_base_seq extends uvm_sequence #(apb_item);

    `uvm_object_utils(apb_base_seq)

    function new(string name = "apb_base_seq");
        super.new(name);
    endfunction

    // APB write operation
    task apb_write(
        input  bit [7:0]  addr,
        input  bit [31:0] wdata,
        input  bit [3:0]  strb,
        output bit        slverr,
        output bit        reset_abort
    );

        apb_item req_local;
        apb_item rsp_local;

        req_local = apb_item::type_id::create("req_local");

        start_item(req_local);

        req_local.addr  = addr;
        req_local.write = 1'b1;
        req_local.wdata = wdata;
        req_local.strb  = strb;

        finish_item(req_local);

        get_response(rsp_local);

        slverr      = rsp_local.slverr;
        reset_abort = rsp_local.reset_abort;

    endtask

    // APB read operation
    task apb_read(
        input  bit [7:0]  addr,
        output logic [31:0] rdata,
        output bit        slverr,
        output bit        reset_abort
    );

        apb_item req_local;
        apb_item rsp_local;

        req_local = apb_item::type_id::create("req_local");

        start_item(req_local);

        req_local.addr  = addr;
        req_local.write = 1'b0;
        req_local.wdata = '0;
        req_local.strb  = '0;

        finish_item(req_local);

        get_response(rsp_local);

        rdata        = rsp_local.rdata;
        slverr       = rsp_local.slverr;
        reset_abort  = rsp_local.reset_abort;

    endtask

    virtual task body();
        `uvm_fatal("APB_SEQ",
            "apb_base_seq is a base class and should not run directly")
    endtask

endclass

class apb_write_seq extends apb_base_seq;

    `uvm_object_utils(apb_write_seq)

    bit [7:0]  addr;
    bit [31:0] wdata;
    bit [3:0]  strb = 4'hf;

    bit slverr;
    bit reset_abort;

    function new(string name = "apb_write_seq");
        super.new(name);
    endfunction

    virtual task body();

        apb_write(
            addr,
            wdata,
            strb,
            slverr,
            reset_abort
        );

    endtask

endclass

class apb_read_seq extends apb_base_seq;

    `uvm_object_utils(apb_read_seq)

    bit [7:0] addr;

    logic [31:0] rdata;

    bit slverr;
    bit reset_abort;

    function new(string name = "apb_read_seq");
        super.new(name);
    endfunction

    virtual task body();

        apb_read(
            addr,
            rdata,
            slverr,
            reset_abort
        );

    endtask

endclass
