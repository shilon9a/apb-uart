class uart_item extends uvm_sequence_item;

    // UART payload
    rand bit [7:0] data;

    // Error injection
    rand bit inject_parity_error;
    rand bit inject_frame_error;

    // Observed error status
    bit parity_error;
    bit frame_error;
    bit reset_abort = 1'b0;

    `uvm_object_utils_begin(uart_item)
        `uvm_field_int(data,                UVM_ALL_ON)
        `uvm_field_int(inject_parity_error, UVM_ALL_ON)
        `uvm_field_int(inject_frame_error,  UVM_ALL_ON)
        `uvm_field_int(parity_error,        UVM_ALL_ON)
        `uvm_field_int(frame_error,         UVM_ALL_ON)
        `uvm_field_int(reset_abort,         UVM_ALL_ON)
    `uvm_object_utils_end

    function new(string name = "uart_item");
        super.new(name);
    endfunction

endclass
