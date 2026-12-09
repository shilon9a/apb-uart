class uart_serial_subscriber extends uvm_subscriber #(uart_item);

    `uvm_component_utils(uart_serial_subscriber)

    covergroup uart_cg with function sample(
        bit [7:0] data,
        bit parity_error,
        bit frame_error
    );

        option.per_instance = 1;

        // Data pattern coverage
        cp_data: coverpoint data {
            bins zero       = {8'h00};
            bins ones       = {8'hff};
            bins alternating = {8'h55, 8'haa};
            bins low_nibble = {8'h0f};
            bins high_nibble = {8'hf0};
            bins other      = default;
        }

        // Parity error coverage
        cp_parity_error: coverpoint parity_error {
            bins normal = {0};
            bins error  = {1};
        }

        // Frame error coverage
        cp_frame_error: coverpoint frame_error {
            bins normal = {0};
            bins error  = {1};
        }

        // Error combination coverage
        error_cross: cross cp_parity_error, cp_frame_error;

    endgroup

    function new(string name = "uart_serial_subscriber",
                 uvm_component parent = null);
        super.new(name, parent);

        uart_cg = new();
    endfunction

    virtual function void write(uart_item t);

        if (t == null) begin
            `uvm_error("UART_COV", "Received null UART item")
            return;
        end

        uart_cg.sample(
            t.data,
            t.parity_error,
            t.frame_error
        );

    endfunction

endclass
