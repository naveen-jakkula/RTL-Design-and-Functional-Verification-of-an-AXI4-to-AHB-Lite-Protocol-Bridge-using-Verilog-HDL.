`timescale 1ns / 1ps

module tb_axi_master_1;

reg ACLK = 1'b0;
reg ARESETn = 1'b0;

wire [31:0] M_AXI_AWADDR;
wire M_AXI_AWVALID;
reg M_AXI_AWREADY = 1'b0;

wire [31:0] M_AXI_WDATA;
wire [3:0] M_AXI_WSTRB;
wire M_AXI_WVALID;
reg M_AXI_WREADY = 1'b0;

reg [1:0] M_AXI_BRESP = 2'b00;
reg M_AXI_BVALID = 1'b0;
wire M_AXI_BREADY;

wire [31:0] M_AXI_ARADDR;
wire M_AXI_ARVALID;
reg M_AXI_ARREADY = 1'b0;

reg [31:0] M_AXI_RDATA = 32'b0;
reg [1:0] M_AXI_RRESP = 2'b00;
reg M_AXI_RVALID = 1'b0;
wire M_AXI_RREADY;

always #5 ACLK = ~ACLK;

axi_master_1 #(
    .ADDR_WIDTH(32),
    .DATA_WIDTH(32)
) dut (
    .ACLK(ACLK),
    .ARESETn(ARESETn),
    .M_AXI_AWADDR(M_AXI_AWADDR),
    .M_AXI_AWVALID(M_AXI_AWVALID),
    .M_AXI_AWREADY(M_AXI_AWREADY),
    .M_AXI_WDATA(M_AXI_WDATA),
    .M_AXI_WSTRB(M_AXI_WSTRB),
    .M_AXI_WVALID(M_AXI_WVALID),
    .M_AXI_WREADY(M_AXI_WREADY),
    .M_AXI_BRESP(M_AXI_BRESP),
    .M_AXI_BVALID(M_AXI_BVALID),
    .M_AXI_BREADY(M_AXI_BREADY),
    .M_AXI_ARADDR(M_AXI_ARADDR),
    .M_AXI_ARVALID(M_AXI_ARVALID),
    .M_AXI_ARREADY(M_AXI_ARREADY),
    .M_AXI_RDATA(M_AXI_RDATA),
    .M_AXI_RRESP(M_AXI_RRESP),
    .M_AXI_RVALID(M_AXI_RVALID),
    .M_AXI_RREADY(M_AXI_RREADY)
);

initial begin
    $display("Starting AXI Master 1 test");

    repeat (3) @(negedge ACLK);
    ARESETn = 1'b1;

    wait (M_AXI_AWVALID);
    if (M_AXI_AWADDR !== 32'h00000010)
        $fatal(1, "AXI Master 1: incorrect AWADDR = %h", M_AXI_AWADDR);

    @(negedge ACLK);
    M_AXI_AWREADY = 1'b1;
    @(negedge ACLK);
    M_AXI_AWREADY = 1'b0;

    wait (M_AXI_WVALID);
    if (M_AXI_WDATA !== 32'h12345678)
        $fatal(1, "AXI Master 1: incorrect WDATA = %h", M_AXI_WDATA);
    if (M_AXI_WSTRB !== 4'b1111)
        $fatal(1, "AXI Master 1: incorrect WSTRB = %b", M_AXI_WSTRB);

    @(negedge ACLK);
    M_AXI_WREADY = 1'b1;
    @(negedge ACLK);
    M_AXI_WREADY = 1'b0;

    wait (M_AXI_BREADY);
    @(negedge ACLK);
    M_AXI_BRESP = 2'b00;
    M_AXI_BVALID = 1'b1;
    @(negedge ACLK);
    M_AXI_BVALID = 1'b0;

    wait (M_AXI_ARVALID);
    if (M_AXI_ARADDR !== 32'h00000010)
        $fatal(1, "AXI Master 1: incorrect ARADDR = %h", M_AXI_ARADDR);

    @(negedge ACLK);
    M_AXI_ARREADY = 1'b1;
    @(negedge ACLK);
    M_AXI_ARREADY = 1'b0;

    wait (M_AXI_RREADY);
    @(negedge ACLK);
    M_AXI_RDATA = 32'h87654321;
    M_AXI_RRESP = 2'b00;
    M_AXI_RVALID = 1'b1;
    @(negedge ACLK);
    M_AXI_RVALID = 1'b0;

    repeat (3) @(posedge ACLK);
    $display("PASS: AXI Master 1 write and read handshakes completed");
    
end

initial begin
    #2000;
    $fatal(1, "TIMEOUT: AXI Master 1 test did not complete");
end

endmodule
