`timescale 1ns / 1ps

 
module APB_UART_Periph (
    // global signals
    input  logic        PCLK,
    input  logic        PRESET,
    // APB Interface Signals
    input  logic [ 3:0] PADDR,
    input  logic        PWRITE,
    input  logic        PENABLE,
    input  logic [31:0] PWDATA,
    input  logic        PSEL,
    output logic [31:0] PRDATA,
    output logic        PREADY,
    // External port
    input  logic        rx,
    output logic        tx,
    // for Verify
    output logic       rx_done_test,
    output logic       rx_full_test,
    output logic       rx_empty_test,
    output logic       tx_full_test,
    output logic       tx_empty_test,
    output logic       tx_busy_test 

);    
  
    logic [7:0] tx_send_data;
    logic [7:0] rx_receive_data;
    logic [7:0] cr;
    logic tx_full;
    logic tx_busy;
    logic rx_ready;


    APB_Slave U_APB_UARTSlav_intf (
        .*,
        .rx_data(rx_receive_data),
        .tx_data(tx_send_data),
        .cr(cr),
        .tx_full(tx_full),
        .tx_busy(tx_busy),
        .rx_ready(rx_ready)
    );



    uart_top U_UART (
        .clk(PCLK),
        .rst(PRESET),
        .tx_send_data(tx_send_data),
        .cr(cr),
        .rx_receive_data(rx_receive_data),
        .rx(rx),
        .tx(tx),
        .tx_full(tx_full),
        .rx_ready(rx_ready),
        .tx_busy(tx_busy),
        .rx_done_test(rx_done_test),
        .rx_full_test(rx_full_test),
        .rx_empty_test(rx_empty_test),
        .tx_full_test(tx_full_test),
        .tx_empty_test(tx_empty_test),
        .tx_busy_test(tx_busy_test)
    );


endmodule


module APB_Slave (
    // global signals
    input  logic        PCLK,
    input  logic        PRESET,
    // APB Interface Signals
    input  logic [ 3:0] PADDR,
    input  logic        PWRITE,
    input  logic        PENABLE,
    input  logic [31:0] PWDATA,
    input  logic        PSEL,
    output logic [31:0] PRDATA,
    output logic        PREADY,
    // interanl port
    input  logic [ 7:0] rx_data,
    output logic [ 7:0] tx_data,
    output logic [ 7:0] cr,
    // uart flag 
    input  logic        tx_full,
    input  logic        tx_busy,
    input  logic        rx_ready
);


    logic [31:0] slv_reg_cr, slv_reg_tx, slv_reg_status;
    logic [7:0] slv_reg_cr_next;  // ✅ 추가: next state
    
    // slv_reg0 -> cr
    // slv_reg1 -> rx_data receive -> readonly (as a cpu) -> LW -> Writeë¬¸ else
    // slv_reg2 -> tx_data recive -> write only (as a cpu) -> SW->  Write ë¬¸ ì•ˆìª½
    assign cr = slv_reg_cr;
    assign tx_data = slv_reg_tx;
    assign slv_reg_status = {30'b0, tx_full, rx_ready};
     
 
    always_ff @(posedge PCLK or posedge PRESET) begin
        if (PRESET) begin
            slv_reg_cr <= 0;
            slv_reg_tx <= 0;
            PREADY <= 0;
        end else begin
            // ê¸°ë³¸ê°’
            PREADY <= 1'b0;
            // APB access
            if (PSEL && PENABLE) begin
                if (PWRITE) begin
                    case (PADDR[3:2])
                        2'd0: begin
                            slv_reg_cr <= PWDATA;
                            PREADY <= 1'b1;
                        end
                        2'd1:
                        if (!tx_full) begin
                            slv_reg_tx <= PWDATA;
                            PREADY <= 1'b1;
                        end else begin
                            PREADY <= 1'b0;
                        end
                    endcase
                end else begin
                    PRDATA <= 32'h0;
                    case (PADDR[3:2])
                        2'd0: begin
                            PRDATA <= slv_reg_cr;
                            PREADY <= 1'b1;
                        end
                        2'd2: begin
                            if (rx_ready) begin
                                PRDATA <= {24'b0, rx_data};
                                PREADY <= 1'b1;
                            end else begin
                                PREADY <= 1'b0;
                            end
                        end
                        2'd3: begin
                            PRDATA <= {24'b0, slv_reg_status};
                            PREADY <= 1'b1;
                        end
                    endcase
                end
            end else begin
                PREADY <= 1'b0;
            end
            // ✅ CR auto-clear 제거!
            // 문제: auto-clear가 write와 같은 cycle에 실행되어 충돌
            // 해결: SW에서 명시적으로 UART_CR = 0x00 하도록 변경
            // if (!(PSEL && PENABLE && PWRITE && (PADDR[3:2] == 2'd0))) begin
            //     slv_reg_cr <= 8'b0;
            // end
        end
    end
    // always_ff @(posedge PCLK, posedge PRESET) begin
    //     if (PRESET) begin
    //         slv_reg_rx <= 0;
    //     end else begin
    //         if (!rx_fifo_empty) begin
    //         slv_reg_rx <= rx_data;    
    //         end
    //     end
    // end
endmodule