`timescale 1ns / 1ps
module baud_tick_gen (
    input        clk,
    input        rst,
    output logic o_b_tick
);
    parameter BAUD = 9600;
    parameter BAUd_TICK_CNT = BAUD * 16;
    parameter FCOUNT = 100_000_000 / BAUd_TICK_CNT;

    logic b_tick_reg;
    assign o_b_tick = b_tick_reg;
    reg [$clog2(FCOUNT)-1:0] counter_reg;

    always_ff @(posedge clk, posedge rst) begin : blockName
        if (rst) begin
            counter_reg <= 0;
            b_tick_reg  <= 0;
        end else begin
            if (counter_reg == FCOUNT - 1) begin
                counter_reg <= 0;
                b_tick_reg  <= 1;
            end else begin
                counter_reg <= counter_reg + 1;
                b_tick_reg  <= 0;
            end
        end
    end
endmodule
