module uart_rx (
  input  logic clk,
  input  logic rst_n,

  input  logic enable_i,
  input  logic [15:0] baud_div_i,
  input  logic parity_en_i,
  input  logic odd_parity_i,

  input  logic rx_i,

  output logic [7:0] data_o,
  output logic parity_error_o,
  output logic frame_error_o,
  output logic busy_o,
  output logic done_o
);

  typedef enum logic [2:0] {
    IDLE,
    START,
    DATA,
    PARITY,
    STOP
  } state_t;

  state_t state_q;

  (* ASYNC_REG = "TRUE" *) logic rx_meta_q, rx_sync_q;
  logic rx_prev_q;

  logic [15:0] baud_q, timer_q;
  logic parity_en_q, odd_parity_q;
  logic [7:0] shift_q;
  logic [2:0] bit_index_q;

  assign busy_o = (state_q != IDLE);

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      rx_meta_q <= 1'b1;
      rx_sync_q <= 1'b1;
      rx_prev_q <= 1'b1;
    end else begin
      rx_meta_q <= rx_i;
      rx_sync_q <= rx_meta_q;
      rx_prev_q <= rx_sync_q;
    end
  end

  always_ff @(posedge clk or negedge rst_n) begin
    // 复位
    if (!rst_n) begin
      state_q        <= IDLE;
      baud_q         <= 16'd16;
      timer_q        <= '0;
      parity_en_q    <= 1'b0;
      odd_parity_q   <= 1'b0;
      shift_q        <= '0;
      bit_index_q    <= '0;

      data_o         <= '0;
      parity_error_o <= 1'b0;
      frame_error_o  <= 1'b0;
      done_o         <= 1'b0;
    end else begin
      // 开始接收数据
      done_o <= 1'b0;

      if (state_q == IDLE) begin
        // 接收功能打开 上一拍还是1 下一拍是0 （捕捉到了1->0的下降沿）
        if (enable_i && rx_prev_q && !rx_sync_q) begin
          // 准备数据
          baud_q         <= baud_div_i;
          parity_en_q    <= parity_en_i;
          odd_parity_q   <= odd_parity_i;
          timer_q        <= (baud_div_i >> 1) - 16'd1;

          shift_q        <= '0;
          bit_index_q    <= '0;
          parity_error_o <= 1'b0;
          frame_error_o  <= 1'b0;

          state_q <= START;
        end
      end else if (timer_q != 0) begin
        // 保持周期
        timer_q <= timer_q - 16'd1;
      end else begin
        // 保持周期完毕 即一个bit传输完毕 要判断下一个bit的类型然后决定要做什么事
        timer_q <= baud_q - 16'd1;

        // 开始后的判断
        case (state_q)
          START: begin
            if (rx_sync_q)
              state_q <= IDLE;
            else
              state_q <= DATA;
          end

          //如果是数据的话 执行
          DATA: begin
            // 两种写法
            //1.shift_q <= {rx_sync_q,7'b0} | {shift_q >>1};
            shift_q<= {rx_sync_q,shift_q[7:1]};

            if (bit_index_q == 3'd7) begin
              if (parity_en_q)
                state_q <= PARITY;
              else
                state_q <= STOP;
            end else begin
              bit_index_q <= bit_index_q + 1'b1;
            end
          end

          //如果是验证位（数据位传输完毕才到校验位所以这里基本不用往回跳了）
          PARITY: begin

            // 到校验位了，shift_q中就是全部的数据了
            parity_error_o <=
                (rx_sync_q != ((^shift_q) ^ odd_parity_q));

            // 不管怎么样 当前这次数据传输就到终点了，状态设置为stop
            state_q <= STOP;
          end

          // 停止
          STOP: begin
            data_o        <= shift_q;
            // 这里是最后的停止位 必须为1，如果不为1那就说明出错了
            frame_error_o <= !rx_sync_q;
            done_o        <= 1'b1;
            state_q       <= IDLE;
          end

          default: state_q <= IDLE;
        endcase
      end
    end
  end

endmodule
