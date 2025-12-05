// uart_tx.sv — 8N1, 16x oversampling tick(i_b_tick)
`timescale 1ns / 1ps
module uart_tx (
    input  logic       clk,
    input  logic       rst,
    input  logic       start_trig,  // 1-cycle pulse, only when !tx_busy
    input  logic       i_b_tick,    // 16x baud tick
    input  logic [7:0] tx_data,
    output logic       tx,
    output logic       tx_busy,
    output logic       tx_busy_test
); 
    typedef enum logic [1:0] {
        IDLE,
        START,
        DATA,
        STOP
    } state_t;
    state_t state, nstate;

    logic [3:0] tick_cnt;  // 0..15
    logic [2:0] bit_idx;  // 0..7
    logic [7:0] shreg;

    // TX line idle high
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            state    <= IDLE;
            tick_cnt <= '0;
            bit_idx  <= '0;
            shreg    <= 8'h00;
            tx       <= 1'b1;
            tx_busy  <= 1'b0;
        end else begin
            // default tick hold
            if (i_b_tick) begin
                case (state)
                    IDLE: begin
                        tx       <= 1'b1;
                        tick_cnt <= 4'd0;
                        bit_idx  <= 3'd0;
                        if (start_trig) begin
                            // Arm a new frame
                            shreg   <= tx_data;
                            tx_busy <= 1'b1;  // busy goes high exactly here
                            state   <= START;
                            tx      <= 1'b0;  // start bit
                        end
                    end
                    START: begin
                        if (tick_cnt == 4'd15) begin
                            tick_cnt <= 4'd0;
                            state    <= DATA;
                            tx       <= shreg[0];  // first data bit
                        end else begin
                            tick_cnt <= tick_cnt + 1'b1;
                            tx       <= 1'b0;  // keep start bit low
                        end
                    end
                    DATA: begin
                        if (tick_cnt == 4'd15) begin
                            tick_cnt <= 4'd0;
                            if (bit_idx == 3'd7) begin
                                state <= STOP;
                                tx    <= 1'b1; // stop bit
                            end else begin
                                bit_idx <= bit_idx + 1'b1;
                                shreg <= {1'b0, shreg[7:1]};  // shift right
                                tx <= shreg[1];  // next bit (since we shifted)
                            end
                        end else begin
                            tick_cnt <= tick_cnt + 1'b1;
                            // hold current bit
                        end
                    end
                    STOP: begin
                        if (tick_cnt == 4'd15) begin
                            // Frame completed
                            tx       <= 1'b1;  // idle
                            tx_busy  <= 1'b0;  // **release busy here**
                            state    <= IDLE;
                            tick_cnt <= 4'd0;
                            bit_idx  <= 3'd0;
                        end else begin
                            tick_cnt <= tick_cnt + 1'b1;
                            tx       <= 1'b1;  // keep stop high
                        end
                    end
                endcase
            end
        end
    end
endmodule

// `timescale 1ns / 1ps
// module uart_tx (
//     input              clk,
//     input              rst,
//     input  logic       start_trig,
//     input  logic       i_b_tick,
//     input  logic [7:0] tx_data,
//     output logic       tx,
//     output logic       tx_busy
// );

//     enum logic [1:0] {
//         IDLE,
//         START,
//         DATA,
//         STOP
//     } fsm_state;

//     logic [1:0] cur, next;
//     logic [3:0] b_tick_cnt_reg, b_tick_cnt_next;
//     logic [2:0] bit_cnt_reg, bit_cnt_next;
//     logic [7:0] data_reg, data_next;
//     logic tx_busy_reg, tx_busy_next;
//     logic tx_reg, tx_next;

//     assign tx = tx_reg;
//     assign tx_busy = tx_busy_reg;

//     always_ff @(posedge clk, posedge rst) begin
//         if (rst) begin
//             cur <= IDLE;
//             b_tick_cnt_reg <= 0;
//             bit_cnt_reg <= 0;
//             data_reg <= 0;
//             tx_busy_reg <= 0;
//             tx_reg <= 1;
//         end else begin
//             cur <= next;
//             b_tick_cnt_reg <= b_tick_cnt_next;
//             bit_cnt_reg <= bit_cnt_next;
//             data_reg <= data_next;
//             tx_busy_reg <= tx_busy_next;
//             tx_reg <= tx_next;
//         end
//     end

//     always_comb begin
//         next = cur;
//         b_tick_cnt_next = b_tick_cnt_reg;
//         bit_cnt_next = bit_cnt_reg;
//         data_next = data_reg;
//         tx_busy_next = tx_busy_reg;
//         tx_next = tx_reg;
//         case (cur)
//             IDLE: begin
//                 tx_next = 1;
//                 tx_busy_next = 0;
//                 if (start_trig) begin
//                     b_tick_cnt_next = 0;
//                     tx_busy_next = 1;
//                     data_next = tx_data;
//                     next = START;
//                 end
//             end
//             START: begin
//                 tx_next = 0;
//                 if (i_b_tick) begin
//                     if (b_tick_cnt_reg == 15) begin
//                         b_tick_cnt_next = 0;
//                         bit_cnt_next = 0;
//                         next = DATA;
//                     end else begin
//                         b_tick_cnt_next = b_tick_cnt_reg + 1;
//                     end
//                 end
//             end
//             DATA: begin
//                 tx_next = data_reg[0];
//                 if (i_b_tick) begin
//                     if (b_tick_cnt_reg == 15) begin
//                         b_tick_cnt_next = 0;
//                         if (bit_cnt_reg == 7) begin
//                             b_tick_cnt_next = 0;
//                             next = STOP;
//                         end else begin
//                             bit_cnt_next = bit_cnt_reg + 1;
//                             data_next = data_reg >> 1;
//                         end
//                     end else begin
//                         b_tick_cnt_next = b_tick_cnt_reg + 1;
//                     end
//                 end
//             end
//             STOP: begin
//                 tx_next = 1;
//                 if (i_b_tick) begin
//                     if (b_tick_cnt_reg == 15) begin
//                         next = IDLE;
//                     end else begin
//                         b_tick_cnt_next = b_tick_cnt_reg + 1;
//                     end
//                 end
//             end
//         endcase
//     end
// endmodule
