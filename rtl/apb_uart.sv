module apb_uart #(
  parameter int unsigned FIFO_DEPTH = 16 // TX/RX FIFO 深度，默认 16 字节
) (
  // ---------------- APB4 从机总线接口（对接 CPU） ----------------
  input  logic        pclk,      // APB 总线时钟（同时驱动内部 UART 和 FIFO）
  input  logic        presetn,   // APB 异步低电平复位

  input  logic        psel,      // 从机选中信号（1：选中当前 UART 外设）
  input  logic        penable,   // 传输使能信号（APB 第 2 拍拉高，进入 Access 阶段）
  input  logic        pwrite,    // 读写方向（1：CPU 写 UART；0：CPU 读 UART）
  input  logic [7:0]  paddr,     // 寄存器字节地址（0x00 ~ 0x1c）
  input  logic [31:0] pwdata,    // CPU 写过来的 32 位数据
  input  logic [3:0]  pstrb,     // 字节写选通（pstrb[0]~[3] 分别对应 pwdata 的 4 个字节是否有效）

  output logic [31:0] prdata,    // 返回给 CPU 的 32 位读数据
  output logic        pready,    // 从机就绪信号（恒为 1，表示零等待，不拖延 CPU）
  output logic        pslverr,   // 从机错误响应（非法地址/非法读写/FIFO满写/FIFO空读等拉高报错）

  // ---------------- 对外 UART 物理引脚 & 中断输出 ----------------
  input  logic        uart_rx_i, // 外部串口串行输入引脚
  output logic        uart_tx_o, // 外部串口串行输出引脚
  output logic        irq_o      // 输出给 CPU/中断控制器的中断请求信号（高有效）
);

  // =========================================================
  // 1. 寄存器地址映射表（APB 偏移地址）
  // =========================================================
  localparam logic [7:0] A_CTRL       = 8'h00; // [RW] 控制寄存器：[0]TX使能 [1]RX使能 [2]校验使能 [3]奇偶选择
  localparam logic [7:0] A_BAUD_DIV   = 8'h04; // [RW] 波特率分频寄存器（16位，要求值 >= 16）
  localparam logic [7:0] A_STATUS     = 8'h08; // [RO] 状态寄存器（忙标志、FIFO空满、FIFO当前数据量）
  localparam logic [7:0] A_TXDATA     = 8'h0c; // [WO] 发送数据寄存器（写入低8位即压入 TX FIFO）
  localparam logic [7:0] A_RXDATA     = 8'h10; // [RO] 接收数据寄存器（读取低10位即从 RX FIFO 弹出1条）
  localparam logic [7:0] A_FIFO_CTRL  = 8'h14; // [WO] FIFO 清空控制：[0]清TX FIFO [1]清RX FIFO
  localparam logic [7:0] A_INTR_STATE = 8'h18; // [RW1C] 中断状态寄存器（写1清零）
  localparam logic [7:0] A_INTR_EN    = 8'h1c; // [RW] 中断使能掩码寄存器（对应位为1才允许拉高 irq_o）

  // 深度为 16 时，数据个数范围为 0~16（共17种可能），所以计数器位宽需 $clog2(16+1) = 5 bit
  localparam int COUNT_W = $clog2(FIFO_DEPTH+1);

  // =========================================================
  // 2. 内部寄存器与连线声明
  // =========================================================
  logic [3:0]  ctrl_q;                   // 控制寄存器实体
  logic [15:0] baud_div_q, baud_next;    // 波特率分频寄存器实体 & 组合逻辑计算出的下一拍值

  logic [4:0]  intr_state_q, intr_en_q;  // 中断状态寄存器实体 & 中断使能寄存器实体
  logic [4:0]  intr_clear, intr_event;   // 软件写1清零掩码 & 硬件触发的中断事件脉冲

  logic        access, write_ok, access_error; // APB 有效访问拍、合法写标志、非法访问错误标志
  logic        tx_clear, rx_clear;             // 清空 TX/RX FIFO 的单拍脉冲

  // 对接 u_tx_fifo 与 u_tx 的连线
  logic        tx_push, tx_pop, tx_wready, tx_ready;
  logic        tx_empty, tx_full, rx_empty, rx_full;
  // 对接 u_rx_fifo 与 u_rx 的连线
  logic        rx_pop, rx_wready, rx_event;

  logic [COUNT_W-1:0] tx_count, rx_count; // TX/RX FIFO 当前缓存的字节数
  logic [7:0]         tx_head, rx_byte;   // TX FIFO 队头字节；RX 接收到的 8-bit 字节
  logic [9:0]         rx_head;            // RX FIFO 队头：{frame_err, parity_err, data[7:0]}

  logic        tx_busy, rx_busy, tx_done, rx_done; // TX/RX 核心状态与完成脉冲
  logic        rx_parity_error, rx_frame_error;    // RX 当前帧的校验错、帧错误标志

  // =========================================================
  // 3. APB 握手控制 & FIFO 读写触发组合逻辑
  // =========================================================
  assign pready   = 1'b1;                       // 零等待周期响应
  assign access   = psel && penable;            // APB Access 阶段（本拍真正执行读写）

  assign pslverr  = access && access_error;     // 仅在有效访问拍对外输出错误响应
  assign write_ok = access && pwrite && !access_error; // 合法且无错的 APB 写操作

  // FIFO_CTRL writes are legal; decode clear independently of write_ok.
  // 写 A_FIFO_CTRL 永远合法：pwdata[0]=1 清 TX FIFO，pwdata[1]=1 清 RX FIFO
  assign tx_clear =
      access && pwrite && (paddr == A_FIFO_CTRL)
      && pstrb[0] && pwdata[0];

  assign rx_clear =
      access && pwrite && (paddr == A_FIFO_CTRL)
      && pstrb[0] && pwdata[1];

  // TX FIFO 出队条件：uart_tx 空闲就绪 && TX FIFO 非空 && 当前没在清零 TX FIFO
  assign tx_pop = tx_ready && !tx_empty && !tx_clear;

  // TX FIFO 入队条件：CPU 合法写 A_TXDATA 且最低字节选通 pstrb[0] 有效
  assign tx_push =
      write_ok && (paddr == A_TXDATA) && pstrb[0];

  // RX FIFO 出队条件：CPU 合法读 A_RXDATA 且 RX FIFO 非空
  assign rx_pop =
      access && !pwrite && (paddr == A_RXDATA) && !rx_empty;

  // RX 有效接收事件：uart_rx 收完一帧且当前没有被软件清零 RX FIFO
  assign rx_event = rx_done && !rx_clear;

  // =========================================================
  // 4. 波特率分频寄存器的字节选通（pstrb）拼接逻辑
  //    支持只写低8位（pstrb[0]）或只写高8位（pstrb[1]）
  // =========================================================
  always_comb begin
    baud_next = baud_div_q; // 未选通的字节保持原值

    if (pstrb[0])
      baud_next[7:0] = pwdata[7:0];

    if (pstrb[1])
      baud_next[15:8] = pwdata[15:8];
  end

  // =========================================================
  // 5. APB 读数据多路选择（prdata）& 访问合法性检查（access_error）
  // =========================================================
  always_comb begin
    prdata       = '0;
    access_error = 1'b0;

    case (paddr)
      A_CTRL: begin
        prdata[3:0] = ctrl_q; // 读出当前控制配置
      end

      A_BAUD_DIV: begin
        prdata[15:0] = baud_div_q;

        // 波特率分频值不允许小于 16（防止 RX 采样失准或定时器下溢），否则报错
        if (pwrite && (baud_next < 16'd16))
          access_error = 1'b1;
      end

      A_STATUS: begin
        // [5:0] 依次为：rx忙、tx忙、rx空、rx满、tx空、tx满
        prdata[5:0] = {
          rx_busy,
          tx_busy,
          rx_empty,
          rx_full,
          tx_empty,
          tx_full
        };

        prdata[15:8]  = tx_count; // TX FIFO 当前数据个数
        prdata[23:16] = rx_count; // RX FIFO 当前数据个数

        // STATUS 为只读寄存器，CPU 尝试写入则报错
        if (pwrite)
          access_error = 1'b1;
      end

      A_TXDATA: begin
        // TXDATA 为只写寄存器（不可读），且 TX FIFO 已满（!tx_wready）时强行写入也报错
        if (!pwrite)
          access_error = 1'b1;
        else if (pstrb[0] && !tx_wready)
          access_error = 1'b1;
      end

      A_RXDATA: begin
        // [9]=帧错误，[8]=奇偶校验错误，[7:0]=接收到的字节
        prdata[9:0] = rx_head;

        // RXDATA 为只读寄存器（不可写），且 RX FIFO 为空时强行读取也报错
        if (pwrite || rx_empty)
          access_error = 1'b1;
      end

      A_FIFO_CTRL: ; // 只写清零脉冲寄存器，读出全 0，不做特殊报错

      A_INTR_STATE: begin
        prdata[4:0] = intr_state_q; // 读出当前挂起的中断状态
      end

      A_INTR_EN: begin
        prdata[4:0] = intr_en_q; // 读出当前中断使能配置
      end

      default: begin
        access_error = 1'b1; // 访问未定义的非法地址，报错
      end
    endcase
  end

  // =========================================================
  // 6. 中断清零（W1C）& 5 路硬件中断事件收集
  // =========================================================
  always_comb begin
    intr_clear = '0;

    // CPU 往 A_INTR_STATE 的哪一位写 1，就清除哪一位中断标志（W1C）
    if (write_ok && (paddr == A_INTR_STATE) && pstrb[0])
      intr_clear = pwdata[4:0];

    intr_event[0] = tx_done;                      // bit0: TX 发送完成一帧
    intr_event[1] = rx_event;                     // bit1: RX 接收到一帧
    intr_event[2] = rx_event && !rx_wready;       // bit2: RX FIFO 满溢出错误（数据丢失）
    intr_event[3] = rx_event && rx_parity_error;  // bit3: RX 奇偶校验错误
    intr_event[4] = rx_event && rx_frame_error;   // bit4: RX 帧格式错误（停止位非1）
  end

  // 只有“发生了”且“被使能了”的中断，才会按位或起来拉高 irq_o 通知 CPU
  assign irq_o = |(intr_state_q & intr_en_q);

  // =========================================================
  // 7. 寄存器实体时序更新（always_ff）
  // =========================================================
  always_ff @(posedge pclk or negedge presetn) begin
    if (!presetn) begin
      ctrl_q       <= '0;     // 复位后默认关闭收发与校验
      baud_div_q   <= 16'd16; // 复位默认分频为 16（满足 >= 16 的合法要求）
      intr_state_q <= '0;
      intr_en_q    <= '0;
    end else begin
      // Hardware events have priority over software W1C.
      // 先按软件 W1C 清零（& ~intr_clear），再叠加本拍新发生的硬件事件（| intr_event）
      intr_state_q <= (intr_state_q & ~intr_clear) | intr_event;

      // 合法的 APB 写操作才更新配置寄存器
      if (write_ok) begin
        case (paddr)
          A_CTRL: begin
            if (pstrb[0])
              ctrl_q <= pwdata[3:0];
          end

          A_BAUD_DIV: begin
            baud_div_q <= baud_next;
          end

          A_INTR_EN: begin
            if (pstrb[0])
              intr_en_q <= pwdata[4:0];
          end

          default: ;
        endcase
      end
    end
  end

  uart_fifo #(
    .WIDTH(8),
    .DEPTH(FIFO_DEPTH)
  ) u_tx_fifo (
    .clk      (pclk),
    .rst_n    (presetn),
    .clear_i  (tx_clear),

    .push_i   (tx_push),
    .wdata_i  (pwdata[7:0]),
    .wready_o (tx_wready),

    .pop_i    (tx_pop),
    .rdata_o  (tx_head),

    .empty_o  (tx_empty),
    .full_o   (tx_full),
    .count_o  (tx_count)
  );

  uart_tx u_tx (
    .clk          (pclk),
    .rst_n        (presetn),

    .enable_i     (ctrl_q[0]),
    .baud_div_i   (baud_div_q),
    .parity_en_i  (ctrl_q[2]),
    .odd_parity_i (ctrl_q[3]),

    .valid_i      (!tx_empty && !tx_clear),
    .data_i       (tx_head),
    .ready_o      (tx_ready),

    .tx_o         (uart_tx_o),
    .busy_o       (tx_busy),
    .done_o       (tx_done)
  );

  uart_rx u_rx (
    .clk            (pclk),
    .rst_n          (presetn),

    .enable_i       (ctrl_q[1]),
    .baud_div_i     (baud_div_q),
    .parity_en_i    (ctrl_q[2]),
    .odd_parity_i   (ctrl_q[3]),

    .rx_i           (uart_rx_i),

    .data_o         (rx_byte),
    .parity_error_o (rx_parity_error),
    .frame_error_o  (rx_frame_error),
    .busy_o         (rx_busy),
    .done_o         (rx_done)
  );

  uart_fifo #(
    .WIDTH(10),
    .DEPTH(FIFO_DEPTH)
  ) u_rx_fifo (
    .clk      (pclk),
    .rst_n    (presetn),
    .clear_i  (rx_clear),

    .push_i   (rx_event),
    .wdata_i  ({rx_frame_error, rx_parity_error, rx_byte}),
    .wready_o (rx_wready),

    .pop_i    (rx_pop),
    .rdata_o  (rx_head),

    .empty_o  (rx_empty),
    .full_o   (rx_full),
    .count_o  (rx_count)
  );

endmodule