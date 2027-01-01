`timescale 1ns / 1ps

module tb_data_width_adapter;

reg clk = 0;
reg reset = 1;
reg start = 0;
reg axi_write = 0;
reg [31:0] axi_wdata = 0;
reg [3:0] axi_wstrb = 0;
reg [31:0] axi_rdata = 0;
wire [15:0] ahb_wdata;
wire [1:0] ahb_wstrb;
wire ahb_write;
wire ahb_valid;
reg ahb_ready = 0;
reg [15:0] ahb_rdata = 0;
wire [31:0] axi_rdata_out;
wire done;

always #5 clk = ~clk;

data_width_adapter dut (
    .clk(clk),
    .reset(reset),
    .start(start),
    .axi_write(axi_write),
    .axi_wdata(axi_wdata),
    .axi_wstrb(axi_wstrb),
    .axi_rdata(axi_rdata),
    .ahb_wdata(ahb_wdata),
    .ahb_wstrb(ahb_wstrb),
    .ahb_write(ahb_write),
    .ahb_valid(ahb_valid),
    .ahb_ready(ahb_ready),
    .ahb_rdata(ahb_rdata),
    .axi_rdata_out(axi_rdata_out),
    .done(done)
);

initial begin
    $display("Starting data width adapter test");

    repeat (2) @(posedge clk);
    reset = 0;

    // 32-bit AXI write becomes two 16-bit AHB transfers.
    @(negedge clk);
    axi_write = 1;
    axi_wdata = 32'hA1B2C3D4;
    axi_wstrb = 4'b1011;
    start = 1;
    @(negedge clk);
    start = 0;

    if (!ahb_valid || !ahb_write)
        $fatal(1, "Write transfer was not started");
    if (ahb_wdata !== 16'hC3D4 || ahb_wstrb !== 2'b11)
        $fatal(1, "Incorrect low-half write data/strobes");

    @(negedge clk);
    ahb_ready = 1;
    @(negedge clk);
    ahb_ready = 0;

    if (!ahb_valid)
        $fatal(1, "Adapter should remain valid for high half");
    if (ahb_wdata !== 16'hA1B2 || ahb_wstrb !== 2'b10)
        $fatal(1, "Incorrect high-half write data/strobes");

    @(negedge clk);
    ahb_ready = 1;
    @(negedge clk);
    ahb_ready = 0;

    if (ahb_valid)
        $fatal(1, "Adapter should clear valid after second half");
    if (!done)
        $fatal(1, "Write completion pulse was not generated");

    // 32-bit AXI read is assembled from two 16-bit AHB reads.
    @(negedge clk);
    axi_write = 0;
    start = 1;
    @(negedge clk);
    start = 0;

    if (!ahb_valid || ahb_write)
        $fatal(1, "Read transfer was not started");

    @(negedge clk);
    ahb_rdata = 16'h5678;
    ahb_ready = 1;
    @(negedge clk);
    ahb_ready = 0;

    @(negedge clk);
    ahb_rdata = 16'h1234;
    ahb_ready = 1;
    @(negedge clk);
    ahb_ready = 0;

    if (ahb_valid)
        $fatal(1, "Read adapter should clear valid after second half");
    if (axi_rdata_out !== 32'h12345678)
        $fatal(1, "Incorrect assembled read data: %h", axi_rdata_out);
    if (!done)
        $fatal(1, "Read completion pulse was not generated");

    $display("PASS: Data width adapter write and read checks passed");
  
end

initial begin
    #2000;
    $fatal(1, "TIMEOUT: Data width adapter test did not complete");
end

endmodule
