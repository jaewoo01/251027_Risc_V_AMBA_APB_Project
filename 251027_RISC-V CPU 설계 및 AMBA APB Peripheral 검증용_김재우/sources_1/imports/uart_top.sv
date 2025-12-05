`timescale 1ns / 1ps

module uart_top (
    //gloabl sigans
    input              clk,
    input              rst,
    // APB Slave Signals
    input  logic [7:0] tx_send_data,
    input  logic [7:0] cr,
    output logic [7:0] rx_receive_data,
    // Uart External Signals
    input  logic       rx,
    output logic       tx,
    // apb slave flag
    output logic       tx_full,
    output logic       rx_ready,
    output logic       tx_busy,
    // debug
    output logic       rx_done_test,
    output logic       rx_full_test,
    output logic       rx_empty_test,
    output logic       tx_full_test,
    output logic       tx_empty_test,
    output logic       tx_busy_test
);
     
    logic       w_b_tick;
    logic       w_rx_done;
    logic [7:0] w_rx_data;
    logic [7:0] w_tx_push_data;
    logic [7:0] w_tx_data; 
    logic       w_tx_full;
    logic       w_tx_fifo_push;
    logic       w_tx_fifo_pop;
    logic       w_tx_fifo_pop_d;    // ✅ 추가: delay 레지스터
    logic       w_tx_start;
    logic       w_tx_start_pulse;   // ✅ 추가: FIFO read pulse
    logic [7:0] cr_d;
 
    assign tx_busy = w_tx_fifo_pop;
    assign rx_ready = ~rx_fifo_empty;
    assign tx_busy_test = w_tx_fifo_pop;

    // ✅ 핵심: TX FIFO read pulse 생성
    // tx_busy의 rising edge (0→1)만 1-cycle pulse 발생
    assign w_tx_start_pulse = w_tx_fifo_pop & ~w_tx_fifo_pop_d;
 
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            cr_d <= 8'd0;
            w_tx_fifo_pop_d <= 1'b0;  // ✅ 추가
        end else begin
            cr_d <= cr;
            w_tx_fifo_pop_d <= w_tx_fifo_pop;  // ✅ 추가: 1 cycle delay
        end
    end
      
    wire w_tx_push_pulse = cr[4] & ~cr_d[4];
    wire w_rx_pop_pulse = cr[0] & ~cr_d[0];

    uart_rx U_UART_RX (
        .clk(clk),
        .rst(rst),
        .i_b_tick(w_b_tick),
        .rx(rx),
        .rx_data(w_rx_data),
        .rx_done(w_rx_done)
        // .rx_done_test(rx_done_test)
    );
     
    fifo U_RX_FIFO (
        .clk(clk),
        .rst(rst),
        .wr(w_rx_done),
        .rd(w_rx_pop_pulse),
        .wdata(w_rx_data),
        .rdata(rx_receive_data),
        .full(),
        .empty(rx_fifo_empty),
        .full_test(rx_full_test),
        .empty_test(rx_empty_test)
    );

    uart_tx U_UART_TX (
        .clk(clk),
        .rst(rst),
        .start_trig(~w_tx_start),
        .i_b_tick(w_b_tick),
        .tx_data(w_tx_data),
        .tx(tx),
        .tx_busy(w_tx_fifo_pop)
    );
    
    fifo U_TX_FIFO (
        .clk(clk),
        .rst(rst),
        .wr(w_tx_push_pulse),
        .rd(w_tx_start_pulse),  // ✅ 수정: ~w_tx_fifo_pop → w_tx_start_pulse
        .wdata(tx_send_data),
        .rdata(w_tx_data),
        .full(tx_full),
        .empty(w_tx_start),
        .full_test(tx_full_test),
        .empty_test(tx_empty_test)
    );

    baud_tick_gen U_B_TCIK_GEN (
        .clk(clk),
        .rst(rst),
        .o_b_tick(w_b_tick)
    );

endmodule

// // uart_top.sv — FIFO 기반 TX/RX, CR falling-edge, STATUS: [0]=RX_READY, [1]=TX_FULL
// `timescale 1ns/1ps
// module uart_top (
//     input  logic        clk,
//     input  logic        rst,
//     // from APB registers
//     input  logic [7:0]  tx_send_data,   // TXDATA write data
//     input  logic [7:0]  cr,             // [0]=RX_POP (1->0), [4]=TX_START (1->0)
//     output logic [7:0]  rx_receive_data,// RXDATA (peek)
//     // pins
//     input  logic        rx,
//     output logic        tx,
//     // status
//     output logic        tx_full,        // TX FIFO full
//     output logic        rx_ready        // !RX FIFO empty
// );
//     // ---------------- CR falling-edge (1->0) ----------------
//     logic [7:0] cr_q;
//     always_ff @(posedge clk or posedge rst) begin
//         if (rst) cr_q <= '0;
//         else     cr_q <= cr;
//     end
//     wire rx_pop_pulse   = (cr_q[0] & ~cr[0]);  // bit0 falling edge
//     wire tx_start_pulse = (cr_q[4] & ~cr[4]);  // bit4 falling edge

//     // ---------------- Baud tick ----------------
//     logic b_tick;
//     baud_tick_gen U_BAUD (.clk(clk), .rst(rst), .o_b_tick(b_tick));

//     // ---------------- RX path with FIFO ----------------
//     // UART RX core
//     logic [7:0] rx_byte_w;
//     logic       rx_done_w;
//     UART_RX U_RX (
//         .clk      (clk),
//         .rst      (rst),
//         .i_b_tick (b_tick),
//         .rx       (rx),
//         .rx_data  (rx_byte_w),
//         .rx_done  (rx_done_w)
//     );

//     // RX FIFO (drop-in: your fifo.sv; assume simple sync FIFO)
//     // Ports assumed: clk,rst,wr_en,rd_en,din,dout,full,empty
//     logic        rx_fifo_wr_en, rx_fifo_rd_en;
//     logic [7:0]  rx_fifo_din,   rx_fifo_dout;
//     logic        rx_fifo_full,  rx_fifo_empty;

//     assign rx_fifo_din   = rx_byte_w;
//     assign rx_fifo_wr_en = rx_done_w & ~rx_fifo_full; // drop if full
//     assign rx_fifo_rd_en = rx_pop_pulse & ~rx_fifo_empty;

//     fifo #(.WIDTH(8), .DEPTH(16)) U_RX_FIFO (
//         .clk   (clk),
//         .rst   (rst),
//         .wr_en (rx_fifo_wr_en),
//         .rd_en (rx_fifo_rd_en),
//         .din   (rx_fifo_din),
//         .dout  (rx_fifo_dout),
//         .full  (rx_fifo_full),
//         .empty (rx_fifo_empty)
//     );

//     // RXDATA is a peek of FIFO head
//     assign rx_receive_data = rx_fifo_dout;
//     assign rx_ready        = ~rx_fifo_empty;

//     // ---------------- TX path with FIFO ----------------
//     // TX FIFO
//     logic        tx_fifo_wr_en, tx_fifo_rd_en;
//     logic [7:0]  tx_fifo_din,   tx_fifo_dout;
//     logic        tx_fifo_full,  tx_fifo_empty;

//     assign tx_fifo_din   = tx_send_data;
//     assign tx_fifo_wr_en = tx_start_pulse & ~tx_fifo_full; // CPU pushes on CR[4] edge
//     // Pop when TX engine is idle and data available (1-cycle strobe created below)

//     fifo #(.WIDTH(8), .DEPTH(16)) U_TX_FIFO (
//         .clk   (clk),
//         .rst   (rst),
//         .wr_en (tx_fifo_wr_en),
//         .rd_en (tx_fifo_rd_en),
//         .din   (tx_fifo_din),
//         .dout  (tx_fifo_dout),
//         .full  (tx_fifo_full),
//         .empty (tx_fifo_empty)
//     );

//     // TX engine
//     logic       tx_busy_w;
//     logic [7:0] tx_data_q;
//     logic       tx_start_trig; // 1-cycle to uart_tx

//     // Default
//     always_ff @(posedge clk or posedge rst) begin
//         if (rst) begin
//             tx_data_q     <= 8'h00;
//             tx_start_trig <= 1'b0;
//         end else begin
//             tx_start_trig <= 1'b0; // default
//             if (!tx_busy_w && !tx_fifo_empty) begin
//                 // pop exactly one byte and start TX this cycle
//                 tx_data_q     <= tx_fifo_dout;
//                 tx_start_trig <= 1'b1;
//             end
//         end
//     end

//     // generate 1-cycle rd_en aligned with start_trig
//     assign tx_fifo_rd_en = tx_start_trig; // pop when we actually start

//     uart_tx U_TX (
//         .clk        (clk),
//         .rst        (rst),
//         .start_trig (tx_start_trig),
//         .i_b_tick   (b_tick),
//         .tx_data    (tx_data_q),
//         .tx         (tx),
//         .tx_busy    (tx_busy_w)
//     );

//     assign tx_full = tx_fifo_full;
// endmodule
