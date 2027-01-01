`timescale 1ns / 1ps

module tb_axi_master_2;

reg ACLK = 0;
reg ARESETn = 0;
wire [31:0] M_AXI_AWADDR;
wire M_AXI_AWVALID;
reg M_AXI_AWREADY = 0;
wire [31:0] M_AXI_WDATA;
wire [3:0] M_AXI_WSTRB;
wire M_AXI_WVALID;
reg M_AXI_WREADY = 0;
reg [1:0] M_AXI_BRESP = 0;
reg M_AXI_BVALID = 0;
wire M_AXI_BREADY;
wire [31:0] M_AXI_ARADDR;
wire M_AXI_ARVALID;
reg M_AXI_ARREADY = 0;
reg [31:0] M_AXI_RDATA = 0;
reg [1:0] M_AXI_RRESP = 0;
reg M_AXI_RVALID = 0;
wire M_AXI_RREADY;

always #5 ACLK = ~ACLK;

axi_master_2 #(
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
    $display("Starting AXI Master 2 test");

    repeat (3) @(posedge ACLK);
    ARESETn = 1;

    wait (M_AXI_AWVALID == 1);
    if (M_AXI_AWADDR !== 32'h00010010)
        $fatal(1, "Incorrect AWADDR: %h", M_AXI_AWADDR);
    @(negedge ACLK);
    M_AXI_AWREADY = 1;
    @(negedge ACLK);
    M_AXI_AWREADY = 0;

    wait (M_AXI_WVALID == 1);
    if (M_AXI_WDATA !== 32'hAABBCCDD)
        $fatal(1, "Incorrect WDATA: %h", M_AXI_WDATA);
    if (M_AXI_WSTRB !== 4'b1111)
        $fatal(1, "Incorrect WSTRB: %b", M_AXI_WSTRB);
    @(negedge ACLK);
    M_AXI_WREADY = 1;
    @(negedge ACLK);
    M_AXI_WREADY = 0;

    wait (M_AXI_BREADY == 1);
    @(negedge ACLK);
    M_AXI_BRESP = 2'b00;
    M_AXI_BVALID = 1;
    @(negedge ACLK);
    M_AXI_BVALID = 0;

    wait (M_AXI_ARVALID == 1);
    if (M_AXI_ARADDR !== 32'h00010010)
        $fatal(1, "Incorrect ARADDR: %h", M_AXI_ARADDR);
    @(negedge ACLK);
    M_AXI_ARREADY = 1;
    @(negedge ACLK);
    M_AXI_ARREADY = 0;

    wait (M_AXI_RREADY == 1);
    @(negedge ACLK);
    M_AXI_RDATA = 32'h12345678;
    M_AXI_RRESP = 2'b00;
    M_AXI_RVALID = 1;
    @(negedge ACLK);
    M_AXI_RVALID = 0;

    repeat (3) @(posedge ACLK);
    $display("PASS: AXI Master 2 completed write and read handshakes");
    
end

initial begin
    #2000;
    $fatal(1, "TIMEOUT: AXI Master 2 test did not complete");
end

endmodule
