`timescale 1ns / 1ps
module Verifi_Top(
    input logic clk,
    input logic rst,
    input logic rx,
    output logic tx,
    output logic rx_done_test,
    output logic       rx_full_test,
    output logic       rx_empty_test,
    output logic       tx_full_test,
    output logic       tx_empty_test,
    output logic       tx_busy_test 
    
    );

    logic [3:0] PADDR;
    logic PWRITE;
    logic PENABLE;
    logic [31:0] PWDATA;
    logic PSEL;
    logic [31:0] PRDATA;
    logic PREADY;


    APB_Master U_APB_MASTER(
    .PCLK(clk),
    .PRESET(rst),
    .PADDR(PADDR),
    .PWRITE(PWRITE),
    .PENABLE(PENABLE),
    .PWDATA(PWDATA),
    .PSEL0(PSEL),
    .PRDATA0(PRDATA),
    .PREADY0(PREADY),
    .transfer(),
    .ready(),
    .write(),
    .addr(),
    .wdata(),
    .rdata()
);

    APB_UART_Periph U_APB_UART(
    .PCLK(clk),
    .PRESET(rst),
    .PADDR(PADDR),
    .PWRITE(PWRITE),
    .PENABLE(PENABLE),
    .PWDATA(PWDATA),
    .PSEL(PSEL),
    .PRDATA(PRDATA),
    .PREADY(PREADY),
    .rx(rx),
    .tx(tx),
    .rx_done_test(rx_done_test),
    .rx_full_test(rx_full_test),
    .rx_empty_test(rx_empty_test),
    .tx_full_test(tx_full_test),
    .tx_empty_test(tx_empty_test),
    .tx_busy_test(tx_busy_test)
    
);    

endmodule
