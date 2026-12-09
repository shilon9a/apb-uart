module uart_tx (
  input  logic clk,
  input  logic rst_n,

  input  logic enable_i,
  input  logic [15:0] baud_div_i,
  input  logic parity_en_i,
  input  logic odd_parity_i,

  input  logic valid_i,
  input  logic [7:0] data_i,
  output logic ready_o,

  output logic tx_o,
  output logic busy_o,
  output logic done_o
);

  logic [10:0] frame_q;
  logic [3:0] bits_left_q;
  logic [15:0] baud_q, timer_q;

  assign ready_o = enable_i && !busy_o;
  assign tx_o = busy_o ? frame_q[0] : 1'b1;

  always_ff @(posedge clk or negedge rst_n) begin

    if (!rst_n) begin
      // uart 协议在空闲态是保持信号线高电平
      // 要准备开始发送数据的时候再拉低，制造一个1->0的下降沿 用于唤醒uart_rx
      // 起源于早期的电报，保持高电平表示电路正常连通着，如果是保持低电平的话
      // 分不清是电路断了，还是没有上电，还是在发送起始位"0"
      frame_q     <= '1;
      bits_left_q <= '0;
      baud_q      <= 16'd16;
      timer_q     <= '0;
      busy_o      <= 1'b0;
      done_o      <= 1'b0;
    end else begin

      // 未进行传输
      done_o <= 1'b0;


      // 输出导线是否繁忙
      if (!busy_o) begin

        // 准备数据并且将busy_o拉高
        if (valid_i && ready_o) begin

          if (parity_en_i) begin
            frame_q <= {
              1'b1,
              ((^data_i) ^ odd_parity_i),
              data_i,
              1'b0
            };
            bits_left_q <= 4'd11;
          end else begin
            frame_q <= {2'b11, data_i, 1'b0};
            bits_left_q <= 4'd10;
          end

          baud_q  <= baud_div_i;
          timer_q <= baud_div_i - 16'd1;
          busy_o  <= 1'b1;
        end

      // busy_o 拉高后，接下来就是传输数据过程
      end else if (timer_q != 0) begin
        // 单个bit保持的波特率
        timer_q <= timer_q - 16'd1;
      end else if (bits_left_q == 1) begin
        // 传输完毕最后一个bit 拉低输出总线的 busy,标记done_o 传输完毕
        busy_o <= 1'b0;
        done_o <= 1'b1;
      end else begin
        // 传输数据的中途过程，每次传输 frame_q[0] 位置的数据
        // 然后bits_left_q记录传输了几个bit了
        // timer_q记录每个bit的波特率周期时长
        frame_q <= {1'b1, frame_q[10:1]};
        bits_left_q <= bits_left_q - 1'b1;
        timer_q <= baud_q - 16'd1;
      end
    end
  end

endmodule
