class uart_random_rx_seq extends uart_base_seq;

    `uvm_object_utils(uart_random_rx_seq)

    int unsigned num_frames;
    int unsigned gap_cycles;

    bit parity_enabled;

    virtual uart_if vif;

    bit [9:0] expected_q[$];

    function new(string name = "uart_random_rx_seq");
        super.new(name);
    endfunction

    virtual task body();

        uart_item tr;

        expected_q.delete();

        for (int i = 0; i < num_frames; i++) begin

            tr = uart_item::type_id::create("tr");

            start_item(tr);

            if (!tr.randomize() with {

                if (local::parity_enabled)
                    inject_parity_error dist {
                        0 := 90,
                        1 := 10
                    };
                else
                    inject_parity_error == 0;

                inject_frame_error dist {
                    0 := 90,
                    1 := 10
                };

            })
                `uvm_fatal("UART_RAND",
                           "UART item randomization failed")

            // Save the expected RXDATA result.
            expected_q.push_back({
                tr.inject_frame_error,
                tr.inject_parity_error,
                tr.data
            });

            finish_item(tr);

            if (tr.reset_abort)
                `uvm_fatal("UART_RAND",
                           "UART frame aborted by reset")

            repeat (gap_cycles)
                @(vif.mon_cb);

        end

    endtask

endclass
