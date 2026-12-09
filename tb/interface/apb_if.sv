interface apb_if (
    input logic pclk,
    input logic presetn
);

    logic        psel;
    logic        penable;
    logic        pwrite;
    logic [7:0]  paddr;
    logic [31:0] pwdata;
    logic [3:0]  pstrb;

    logic [31:0] prdata;
    logic        pready;
    logic        pslverr;

    // Driver clocking block
    clocking drv_cb @(posedge pclk);
        default input #1step output #0;

        input presetn;

        output psel;
        output penable;
        output pwrite;
        output paddr;
        output pwdata;
        output pstrb;

        input prdata;
        input pready;
        input pslverr;
    endclocking

    // Monitor clocking block
    clocking mon_cb @(posedge pclk);
        default input #1step;

        input presetn;

        input psel;
        input penable;
        input pwrite;
        input paddr;
        input pwdata;
        input pstrb;

        input prdata;
        input pready;
        input pslverr;
    endclocking

endinterface
