class uart_base_seq extends uvm_sequence #(uart_item);

    `uvm_object_utils(uart_base_seq)

    bit reset_abort;

    function new(string name = "uart_base_seq");
        super.new(name);
    endfunction

    // Send one UART frame
    task send_byte(
        input bit [7:0] data,
        input bit parity_error = 0,
        input bit frame_error  = 0
    );

        uart_item req_local;

        req_local = uart_item::type_id::create("req_local");

        start_item(req_local);

        req_local.data = data;

        req_local.inject_parity_error = parity_error;
        req_local.inject_frame_error  = frame_error;

        req_local.reset_abort = 0;

        finish_item(req_local);

        reset_abort = req_local.reset_abort;

    endtask

    virtual task body();
        `uvm_fatal("UART_SEQ",
            "uart_base_seq is a base class and should not run directly")
    endtask

endclass

class uart_send_seq extends uart_base_seq;

    `uvm_object_utils(uart_send_seq)

    rand bit [7:0] data;

    bit inject_parity_error = 0;
    bit inject_frame_error  = 0;

    function new(string name = "uart_send_seq");
        super.new(name);
    endfunction

    virtual task body();

        send_byte(
            data,
            inject_parity_error,
            inject_frame_error
        );

    endtask

endclass
