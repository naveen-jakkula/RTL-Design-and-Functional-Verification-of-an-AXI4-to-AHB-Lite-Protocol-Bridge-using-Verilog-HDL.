`timescale 1ns / 1ps

module tb_ahb_slave;

reg HCLK = 1'b0;
reg HRESETn = 1'b0;

reg HSEL = 1'b0;
reg [31:0] HADDR = 32'b0;
reg [1:0] HTRANS = 2'b00;
reg HWRITE = 1'b0;
reg [2:0] HSIZE = 3'b010;
reg [2:0] HBURST = 3'b000;
reg [31:0] HWDATA = 32'b0;

wire [31:0] HRDATA;
wire HREADYOUT;
wire HRESP;

always #5 HCLK = ~HCLK;

ahb_slave dut (
    .HCLK(HCLK),
    .HRESETn(HRESETn),
    .HSEL(HSEL),
    .HADDR(HADDR),
    .HTRANS(HTRANS),
    .HWRITE(HWRITE),
    .HSIZE(HSIZE),
    .HBURST(HBURST),
    .HWDATA(HWDATA),
    .HRDATA(HRDATA),
    .HREADYOUT(HREADYOUT),
    .HRESP(HRESP)
);

initial begin
    $display("Starting AHB slave test");

    repeat (3) @(negedge HCLK);
    HRESETn = 1'b1;

    if (HREADYOUT !== 1'b1 || HRESP !== 1'b0)
        $fatal(1, "AHB slave: reset response is incorrect");

    // Write 32'hDEADBEEF to address 0x10.
    @(negedge HCLK);
    HSEL = 1'b1;
    HADDR = 32'h00000010;
    HTRANS = 2'b10;
    HWRITE = 1'b1;

    @(negedge HCLK);
    HSEL = 1'b0;
    HTRANS = 2'b00;
    HWDATA = 32'hDEADBEEF;

    @(negedge HCLK);

    // Read back from the same address.
    HSEL = 1'b1;
    HADDR = 32'h00000010;
    HTRANS = 2'b10;
    HWRITE = 1'b0;

    @(negedge HCLK);
    #1;
    if (HRDATA !== 32'hDEADBEEF)
        $fatal(1, "AHB slave: readback mismatch, got %h", HRDATA);

    if (HREADYOUT !== 1'b1 || HRESP !== 1'b0)
        $fatal(1, "AHB slave: response outputs are incorrect");

    $display("PASS: AHB slave write/readback test completed");
   
end

initial begin
    #2000;
    $fatal(1, "TIMEOUT: AHB slave test did not complete");
end

endmodule
