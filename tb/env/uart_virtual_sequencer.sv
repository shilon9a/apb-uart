class uart_virtual_sequencer extends uvm_sequencer;

    `uvm_component_utils(uart_virtual_sequencer)

    // Sub-sequencer handles
    apb_sequencer  apb_sqr;
    uart_sequencer uart_sqr;

    // Environment configuration
    uart_env_cfg cfg;

    function new(string name = "uart_virtual_sequencer",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

endclass
