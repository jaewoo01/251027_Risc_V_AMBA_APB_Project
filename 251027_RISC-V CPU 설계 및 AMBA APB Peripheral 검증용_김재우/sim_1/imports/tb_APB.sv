`timescale 1ns / 1ps

interface apb_master_if (
    input logic clk,
    input logic reset
);
    logic        transfer;
    logic        write;
    logic [31:0] addr;
    logic [31:0] wdata;
    logic [31:0] rdata;
    logic        ready;
endinterface  //apb_interf

class transaction;
    logic transfer;
    logic write;
    rand logic [31:0] addr;
    rand logic [31:0] wdata;
    logic [31:0] rdata;

    constraint c_addr {
        addr inside
            {[32'h1000_0000 : 32'h1000_000c], [32'h1000_1000 : 32'h1000_100c],
             [32'h1000_2000 : 32'h1000_200c], [32'h1000_3000 : 32'h1000_300c]};
        addr % 4 == 0;
    }
    task automatic print(string name);
        $display(
            "%t: [%s], transfer = %h, write = %h, addr = %h, wdata = %h, rdata = %h",
            $time, name, transfer, write, addr, wdata, rdata);

    endtask  //automatic print

endclass  //transaction1

class apbSignal;
    transaction t;
    virtual apb_master_if m_if;
    // logic [31:0] rdata;
    // logic        ready;

    function new(virtual apb_master_if m_if);
        this.m_if = m_if;
        this.t = new();
    endfunction  //new()

    task automatic send();  //logic [31:0] addr);
        t.transfer = 1'b1;
        t.write    = 1'b1;
        m_if.transfer <= t.transfer;
        m_if.write    <= t.write;
        m_if.addr     <= t.addr;
        m_if.wdata    <= t.wdata;
        @(posedge m_if.clk);
        m_if.transfer <= 1'b0;
        @(posedge m_if.clk);
        wait (m_if.ready);
        t.print("SEND");
        @(posedge m_if.clk);
    endtask  //automatic

    task automatic receive();
        t.transfer = 1'b1;
        t.write    = 1'b0;
        m_if.transfer <= t.transfer;
        m_if.write    <= t.write;
        m_if.addr     <= t.addr;
        @(posedge m_if.clk);
        m_if.transfer <= 1'b0;
        @(posedge m_if.clk);
        wait (m_if.ready);
        t.rdata = m_if.rdata;
        t.print("RECEIVE");
        compare();
        @(posedge m_if.clk);
    endtask  //automatic

    task automatic compare();
        if (t.wdata == t.rdata) begin
            $display("Pass!! wdata:%h, rdata: %h", t.wdata, t.rdata);
        end else begin
            $display("Fail!! wdata: %h, rdata: %h", t.wdata, t.rdata);
        end
    endtask  //automatic compare

    task automatic run(int count);
        repeat (count) begin
            t.randomize();
            send();
            receive();
        end
    endtask  //automatic run
endclass  //apbSignal


module tb_APB ();

    // global signals
    logic        PCLK;
    logic        PRESET;
    // APB Interface Signals
    logic [ 3:0] PADDR;
    logic        PWRITE;
    //logic        PSEL;
    logic        PENABLE;
    logic [31:0] PWDATA;
    logic [31:0] PRDATA;
    logic        PREADY;

    logic        PSEL0;
    logic        PSEL1;
    logic        PSEL2;
    logic        PSEL3;
    logic [31:0] PRDATA0;
    logic [31:0] PRDATA1;
    logic [31:0] PRDATA2;
    logic [31:0] PRDATA3;
    logic        PREADY0;
    logic        PREADY1;
    logic        PREADY2;
    logic        PREADY3;

    // Internal Interface Signals
    // logic            transfer;
    // logic            write;
    // logic     [31:0] addr;
    // logic     [31:0] wdata;
    // logic     [31:0] rdata;
    // logic            ready;

    apb_master_if m_if (
        PCLK,
        PRESET
    );



    APB_Master dut_mamger (
        .*,
        .transfer(m_if.transfer),
        .write   (m_if.write),
        .addr    (m_if.addr),
        .wdata   (m_if.wdata),
        .rdata   (m_if.rdata),
        .ready   (m_if.ready)
    );
    APB_UART_Periph dut_slave(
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

    always #5 PCLK = ~PCLK;

    initial begin
        #00 PCLK = 0;
        PRESET = 1;
        #10 PRESET = 0;
    end

    apbSignal apbSignalTester;  // handler

    initial begin

        apbSignalTester = new(m_if);

        repeat (3) @(posedge PCLK);

        apbSignalTester.run(100);

        @(posedge PCLK);
        #20;
        $finish;
    end
endmodule
