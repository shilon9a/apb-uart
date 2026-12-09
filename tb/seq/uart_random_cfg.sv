class uart_random_cfg extends uvm_object;

    `uvm_object_utils(uart_random_cfg)

    // Random configuration
    rand int unsigned baud_div;
    rand bit [1:0] parity_mode;
    rand int unsigned gap_cycles;

    // Random burst length
    rand int unsigned tx_num;
    rand int unsigned rx_num;

    // Random TX payloads
    rand bit [7:0] tx_payload[];

    // Remaining transaction budget
    int unsigned tx_left;
    int unsigned rx_left;

    constraint baud_c {
        baud_div inside {[16:64]};
    }

    constraint parity_c {
        parity_mode dist {
            0 := 1,
            1 := 1,
            2 := 1
        };
    }

    constraint gap_c {
        gap_cycles inside {[0:8]};
    }

    constraint burst_c {
        tx_num inside {[0:16]};
        rx_num inside {[0:16]};

        tx_num <= tx_left;
        rx_num <= rx_left;

        (tx_num + rx_num) > 0;

        tx_payload.size() == tx_num;
    }

    function new(string name = "uart_random_cfg");
        super.new(name);
    endfunction

endclass
