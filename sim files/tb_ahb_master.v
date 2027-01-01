`timescale 1ns / 1ps

module tb_ahb_master;

reg HCLK = 1'b0;
reg HRESETn = 1'b0;

reg start = 1'b0;
reg write_en = 1'b0;
reg [31:0] addr = 32'b0;
reg [31:0] wdata = 32'b0;

reg [31:0] HRDATA = 32'b0;
reg HREADY = 1'b1;
reg HRESP = 1'b0;

wire [31:0] HADDR;
wire [1:0] HTRANS;
wire HWRITE;
wire [2:0] HSIZE;
wire [2:0] HBURST;
wire [31:0] HWDATA;

wire [31:0] rdata;
wire done;
wire error;

always #5 HCLK = ~HCLK;

ahb_master dut (
    .HCLK(HCLK),
    .HRESETn(HRESETn),
    .start(start),
    .write_en(write_en),
    .addr(addr),
    .wdata(wdata),
    .HRDATA(HRDATA),
    .HREADY(HREADY),
    .HRESP(HRESP),
    .HADDR(HADDR),
    .HTRANS(HTRANS),
    .HWRITE(HWRITE),
    .HSIZE(HSIZE),
    .HBURST(HBURST),
    .HWDATA(HWDATA),
    .rdata(rdata),
    .done(done),
    .error(error)
);

initial begin
    $display("Starting AHB master test");

    repeat (3) @(negedge HCLK);
    HRESETn = 1'b1;

    // Test a write transfer.
    @(negedge HCLK);
    addr = 32'h00000020;
    wdata = 32'hA5A55A5A;
    write_en = 1'b1;
    start = 1'b1;

    @(negedge HCLK);
    start = 1'b0;

    wait (HTRANS == 2'b10);
    if (HADDR !== 32'h00000020)
        $fatal(1, "AHB master: incorrect write address");
    if (HWRITE !== 1'b1)
        $fatal(1, "AHB master: write control is incorrect");
    if (HWDATA !== 32'hA5A55A5A)
        $fatal(1, "AHB master: write data is incorrect");
    if (HSIZE !== 3'b010 || HBURST !== 3'b000)
        $fatal(1, "AHB master: HSIZE or HBURST is incorrect");

    wait (done);
    if (error)
        $fatal(1, "AHB master: unexpected error on write");
    $display("PASS: AHB write control and completion checked");

    // Test a read transfer.
    @(negedge HCLK);
    addr = 32'h00000024;
    write_en = 1'b0;
    HRDATA = 32'h1234ABCD;
    start = 1'b1;

    @(negedge HCLK);
    start = 1'b0;

    wait (HTRANS == 2'b10);
    if (HADDR !== 32'h00000024 || HWRITE !== 1'b0)
        $fatal(1, "AHB master: incorrect read address/control");

    wait (done);
    if (rdata !== 32'h1234ABCD)
        $fatal(1, "AHB master: incorrect read data = %h", rdata);

    $display("PASS: AHB read data and completion checked");
    
end

initial begin
    #2000;
    $fatal(1, "TIMEOUT: AHB master test did not complete");
end

endmodule
