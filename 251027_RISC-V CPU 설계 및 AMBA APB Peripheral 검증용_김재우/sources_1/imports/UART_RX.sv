`timescale 1ns / 1ps
module uart_rx (
    input              clk,
    input              rst,
    input  logic       i_b_tick,
    input  logic       rx,
    output logic [7:0] rx_data,
    output logic       rx_done,
    output logic       rx_done_test
);

    enum logic [1:0] {
        IDLE,
        START,
        DATA,
        STOP
    } fsm_state;
    logic [1:0] cur, next;
    logic [4:0] b_tick_cnt_reg, b_tick_cnt_next;
    logic [2:0] bit_cnt_reg, bit_cnt_next;
    logic rx_done_reg, rx_done_next;
    logic [7:0] rx_buf_reg, rx_buf_next;

    assign rx_data = rx_buf_reg;
    assign rx_done = rx_done_reg;
    assign rx_done_test = rx_done_reg;
    
 // sequential
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            cur            <= IDLE;
            b_tick_cnt_reg <= 0;
            bit_cnt_reg    <= 0;
            rx_buf_reg     <= 0;
            rx_done_reg    <= 0;
        end else begin
            cur            <= next;
            b_tick_cnt_reg <= b_tick_cnt_next;
            bit_cnt_reg    <= bit_cnt_next;
            rx_buf_reg     <= rx_buf_next;
            rx_done_reg    <= rx_done_next;
        end
    end

    // combinational FSM
    always_comb begin
        // defaults
        next            = cur;
        b_tick_cnt_next = b_tick_cnt_reg;
        bit_cnt_next    = bit_cnt_reg;
        rx_buf_next     = rx_buf_reg;
        rx_done_next    = 0;

        case (cur)
        // -------------------------------- IDLE
        IDLE: begin
            if (i_b_tick && !rx) begin         // start edge detect
                b_tick_cnt_next = 0;
                next = START;
            end
        end

        // -------------------------------- START
        START: begin
            if (i_b_tick) begin
                if (b_tick_cnt_reg == 7) begin // 중앙 샘플링
                    if (!rx) begin              // start bit 재확인
                        b_tick_cnt_next = 0;
                        bit_cnt_next    = 0;
                        next = DATA;
                    end else begin              // 노이즈면 복귀
                        next = IDLE;
                    end
                end else begin
                    b_tick_cnt_next = b_tick_cnt_reg + 1;
                end
            end
        end

        // -------------------------------- DATA
        DATA: begin
            if (i_b_tick) begin
                if (b_tick_cnt_reg == 15) begin
                    // 16 tick마다 데이터 샘플링 (LSB first)
                    rx_buf_next = {rx, rx_buf_reg[7:1]};
                    b_tick_cnt_next = 0;

                    if (bit_cnt_reg == 7) begin
                        bit_cnt_next = 0;
                        next = STOP;
                    end else begin
                        bit_cnt_next = bit_cnt_reg + 1;
                    end
                end else begin
                    b_tick_cnt_next = b_tick_cnt_reg + 1;
                end
            end
        end

        // -------------------------------- STOP
        STOP: begin
            if (i_b_tick) begin
                if (b_tick_cnt_reg == 15) begin
                    b_tick_cnt_next = 0;
                    rx_done_next    = 1;   // 1-클록 펄스
                    next = IDLE;
                end else begin
                    b_tick_cnt_next = b_tick_cnt_reg + 1;
                end
            end
        end
        endcase
    end

endmodule
