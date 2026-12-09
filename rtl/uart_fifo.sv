module uart_fifo #(
  parameter int unsigned WIDTH = 8,
  parameter int unsigned DEPTH = 16
) (
  input  logic clk,
  input  logic rst_n,

  input  logic clear_i,

  input  logic push_i,
  input  logic [WIDTH-1:0] wdata_i,
  output logic wready_o,

  input  logic pop_i,
  output logic [WIDTH-1:0] rdata_o,

  output logic empty_o,
  output logic full_o,
  output logic [$clog2(DEPTH+1)-1:0] count_o
);

  localparam int PTR_W = (DEPTH > 1) ? $clog2(DEPTH) : 1;

  logic [WIDTH-1:0] mem [0:DEPTH-1];
  logic [PTR_W-1:0] wr_ptr_q, rd_ptr_q;
  logic push_ok, pop_ok;

  assign empty_o = (count_o == 0);
  assign full_o  = (count_o == DEPTH);
  assign rdata_o = empty_o ? '0 : mem[rd_ptr_q];

  assign pop_ok   = pop_i && !empty_o && !clear_i;
  assign wready_o = !clear_i && (!full_o || pop_ok);
  assign push_ok  = push_i && wready_o;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      wr_ptr_q <= '0;
      rd_ptr_q <= '0;
      count_o  <= '0;
    end else if (clear_i) begin
      wr_ptr_q <= '0;
      rd_ptr_q <= '0;
      count_o  <= '0;
    end else begin
      if (push_ok) begin
        mem[wr_ptr_q] <= wdata_i;

        if (wr_ptr_q == DEPTH-1)
          wr_ptr_q <= '0;
        else
          wr_ptr_q <= wr_ptr_q + 1'b1;
      end

      if (pop_ok) begin
        if (rd_ptr_q == DEPTH-1)
          rd_ptr_q <= '0;
        else
          rd_ptr_q <= rd_ptr_q + 1'b1;
      end

      case ({push_ok, pop_ok})
        2'b10: count_o <= count_o + 1'b1;
        2'b01: count_o <= count_o - 1'b1;
        default: ;
      endcase
    end
  end

endmodule
