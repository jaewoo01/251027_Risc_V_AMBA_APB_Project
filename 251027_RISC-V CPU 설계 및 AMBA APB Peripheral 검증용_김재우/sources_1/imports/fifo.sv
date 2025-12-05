`timescale 1ns / 1ps

module fifo (
    input  logic       clk,
    input  logic       rst,
    input  logic       wr,
    input  logic       rd,
    input  logic [7:0] wdata,
    output logic [7:0] rdata,
    output logic       full,
    output logic       empty,
    output logic       full_test,
    output logic       empty_test 
);
    logic [6:0] waddr, raddr;
    logic wr_en;
    assign wr_en = wr & ~full;
    register_file U_REG_FILE (
        .*,
        .wr(wr_en)
    ); 
    fifo_cu U_FIFO_CU (.*);
endmodule

module register_file #(
    parameter AWIDTH = 7
) (
    input  logic              clk,
    input  logic              wr,
    input  logic [       7:0] wdata,
    input  logic [AWIDTH-1:0] waddr,
    input  logic [AWIDTH-1:0] raddr,
    output logic [       7:0] rdata
);
    logic [7:0] ram[0:2**AWIDTH - 1];

    assign rdata = ram[raddr];

    always_ff @(posedge clk) begin : blockName
        if (wr) begin
            ram[waddr] <= wdata;
        end
    end

endmodule

module fifo_cu #(
    parameter AWIDTH = 7
) (
    input  logic                clk,
    input  logic                rst,
    input  logic                wr,
    input  logic                rd,
    output logic                full,
    output logic                empty,
    output logic [AWIDTH - 1:0] waddr,
    output logic [AWIDTH - 1:0] raddr,
    output logic       full_test,
    output logic       empty_test 


);
    logic [AWIDTH-1:0] waddr_reg, waddr_next;
    logic [AWIDTH-1:0] raddr_reg, raddr_next;
    logic full_reg, full_next;
    logic empty_reg, empty_next;

    assign full  = full_reg;
    assign empty = empty_reg;
    assign waddr = waddr_reg;
    assign raddr = raddr_reg;
    assign full_test = full_reg;
    assign empty_test = empty_reg;

    always_ff @(posedge clk, posedge rst) begin
        if (rst) begin
            waddr_reg <= 0;
            raddr_reg <= 0;
            full_reg  <= 0;
            empty_reg <= 1;
        end else begin
            waddr_reg <= waddr_next;
            raddr_reg <= raddr_next;
            full_reg  <= full_next;
            empty_reg <= empty_next;
        end
    end

    always_comb begin
        waddr_next = waddr_reg;
        raddr_next = raddr_reg;
        full_next  = full_reg;
        empty_next = empty_reg;
        case ({
            wr, rd
        })
            2'b01: begin
                if (!empty_reg) begin
                    full_next = 0;
                    raddr_next = raddr_reg + 1;
                    if (waddr_reg == raddr_next) begin
                        empty_next = 1;
                    end
                end
            end
            2'b10: begin
                if (!full_reg) begin
                    empty_next = 0;
                    waddr_next = waddr_reg + 1;
                    if (waddr_next == raddr_reg) begin
                        full_next = 1;
                    end
                end
            end
            2'b11: begin
                if (full_reg) begin
                    raddr_next = raddr_reg + 1;
                    full_next  = 0;
                end else if (empty_reg) begin
                    waddr_next = waddr_reg + 1;
                    empty_next = 0;
                end else begin
                    raddr_next = raddr_reg + 1;
                    waddr_next = waddr_reg + 1;
                end
            end
        endcase
    end

endmodule
