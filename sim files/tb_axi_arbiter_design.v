`timescale 1ns / 1ps
module tb_axi_arbiter_design;
reg ACLK=0, ARESETn=0;
always #5 ACLK=~ACLK;

reg [31:0] M1_AWADDR=0, M1_WDATA=0, M1_ARADDR=0;
reg [3:0] M1_WSTRB=4'hF;
reg M1_AWVALID=0, M1_WVALID=0, M1_BREADY=0, M1_ARVALID=0, M1_RREADY=0;
wire M1_AWREADY, M1_WREADY, M1_BVALID, M1_ARREADY, M1_RVALID;
wire [1:0] M1_BRESP, M1_RRESP;
wire [31:0] M1_RDATA;

reg [31:0] M2_AWADDR=0, M2_WDATA=0, M2_ARADDR=0;
reg [3:0] M2_WSTRB=4'hF;
reg M2_AWVALID=0, M2_WVALID=0, M2_BREADY=0, M2_ARVALID=0, M2_RREADY=0;
wire M2_AWREADY, M2_WREADY, M2_BVALID, M2_ARREADY, M2_RVALID;
wire [1:0] M2_BRESP, M2_RRESP;
wire [31:0] M2_RDATA;

wire [31:0] S_AWADDR, S_WDATA, S_ARADDR;
wire [3:0] S_WSTRB;
wire S_AWVALID, S_WVALID, S_BREADY, S_ARVALID, S_RREADY;
reg S_AWREADY=1, S_WREADY=1, S_BVALID=0, S_ARREADY=1, S_RVALID=0;
reg [1:0] S_BRESP=0, S_RRESP=0;
reg [31:0] S_RDATA=0;
wire ACTIVE_MASTER, BUSY;
integer errors=0;

axi_arbiter DUT (
.ACLK(ACLK), .ARESETn(ARESETn),
.M1_AWADDR(M1_AWADDR), .M1_AWVALID(M1_AWVALID), .M1_AWREADY(M1_AWREADY),
.M1_WDATA(M1_WDATA), .M1_WSTRB(M1_WSTRB), .M1_WVALID(M1_WVALID), .M1_WREADY(M1_WREADY),
.M1_BRESP(M1_BRESP), .M1_BVALID(M1_BVALID), .M1_BREADY(M1_BREADY),
.M1_ARADDR(M1_ARADDR), .M1_ARVALID(M1_ARVALID), .M1_ARREADY(M1_ARREADY),
.M1_RDATA(M1_RDATA), .M1_RRESP(M1_RRESP), .M1_RVALID(M1_RVALID), .M1_RREADY(M1_RREADY),
.M2_AWADDR(M2_AWADDR), .M2_AWVALID(M2_AWVALID), .M2_AWREADY(M2_AWREADY),
.M2_WDATA(M2_WDATA), .M2_WSTRB(M2_WSTRB), .M2_WVALID(M2_WVALID), .M2_WREADY(M2_WREADY),
.M2_BRESP(M2_BRESP), .M2_BVALID(M2_BVALID), .M2_BREADY(M2_BREADY),
.M2_ARADDR(M2_ARADDR), .M2_ARVALID(M2_ARVALID), .M2_ARREADY(M2_ARREADY),
.M2_RDATA(M2_RDATA), .M2_RRESP(M2_RRESP), .M2_RVALID(M2_RVALID), .M2_RREADY(M2_RREADY),
.S_AWADDR(S_AWADDR), .S_AWVALID(S_AWVALID), .S_AWREADY(S_AWREADY),
.S_WDATA(S_WDATA), .S_WSTRB(S_WSTRB), .S_WVALID(S_WVALID), .S_WREADY(S_WREADY),
.S_BRESP(S_BRESP), .S_BVALID(S_BVALID), .S_BREADY(S_BREADY),
.S_ARADDR(S_ARADDR), .S_ARVALID(S_ARVALID), .S_ARREADY(S_ARREADY),
.S_RDATA(S_RDATA), .S_RRESP(S_RRESP), .S_RVALID(S_RVALID), .S_RREADY(S_RREADY),
.ACTIVE_MASTER(ACTIVE_MASTER), .BUSY(BUSY)
);

initial begin
    repeat(3) @(posedge ACLK);
    @(negedge ACLK); ARESETn=1;
    $display("START AXI ROUND-ROBIN ARBITER TEST");

    // Both masters request write together. Reset priority is M1.
    @(negedge ACLK);
    M1_AWADDR=32'h10; M1_AWVALID=1;
    M2_AWADDR=32'h10010; M2_AWVALID=1;
    #1;
    if (!(S_AWVALID && S_AWADDR==32'h10 && M1_AWREADY && !M2_AWREADY && !ACTIVE_MASTER)) begin
        $display("FAIL: M1 was not selected first"); errors=errors+1;
    end else $display("PASS: M1 selected first");
    @(posedge ACLK);
    @(negedge ACLK); M1_AWVALID=0; M2_AWVALID=0;
    M1_WDATA=32'h12345678; M1_WVALID=1; M1_BREADY=1;
    @(posedge ACLK);
    if (!(S_WVALID && S_WDATA==32'h12345678 && M1_WREADY)) begin
        $display("FAIL: M1 write data not routed"); errors=errors+1;
    end
    @(negedge ACLK); M1_WVALID=0; S_BVALID=1;
    wait(S_BREADY===1'b1);
    @(posedge ACLK);
    @(negedge ACLK); S_BVALID=0; M1_BREADY=0;

    // Round-robin should now select M2.
    M2_AWADDR=32'h10010; M2_AWVALID=1;
    #1;
    if (!(S_AWVALID && S_AWADDR==32'h10010 && M2_AWREADY && !M1_AWREADY && ACTIVE_MASTER)) begin
        $display("FAIL: M2 was not selected second"); errors=errors+1;
    end else $display("PASS: M2 selected second");
    @(posedge ACLK);
    @(negedge ACLK); M2_AWVALID=0;
    M2_WDATA=32'hAABBCCDD; M2_WVALID=1; M2_BREADY=1;
    @(posedge ACLK);
    if (!(S_WVALID && S_WDATA==32'hAABBCCDD && M2_WREADY)) begin
        $display("FAIL: M2 write data not routed"); errors=errors+1;
    end
    @(negedge ACLK); M2_WVALID=0; S_BVALID=1;
    wait(S_BREADY===1'b1);
    @(posedge ACLK);
    @(negedge ACLK); S_BVALID=0; M2_BREADY=0;

    // After M2 completes, priority returns to M1 for reads.
    M1_ARADDR=32'h20; M1_ARVALID=1;
    M2_ARADDR=32'h10020; M2_ARVALID=1;
    #1;
    if (!(S_ARVALID && S_ARADDR==32'h20 && M1_ARREADY && !M2_ARREADY)) begin
        $display("FAIL: M1 read request not selected"); errors=errors+1;
    end else $display("PASS: M1 read request selected");
    @(posedge ACLK);
    @(negedge ACLK); M1_ARVALID=0; M2_ARVALID=0;
    M1_RREADY=1; M2_RREADY=1; S_RDATA=32'hCAFEBABE; S_RVALID=1;
    #1;
    if (!(M1_RVALID && !M2_RVALID && S_RREADY)) begin
        $display("FAIL: Read response not routed only to M1"); errors=errors+1;
    end else $display("PASS: Read response routed to M1 only");
    @(posedge ACLK);
    @(negedge ACLK); S_RVALID=0; M1_RREADY=0; M2_RREADY=0;

    // Next read should be granted to M2.
    M2_ARADDR=32'h10024; M2_ARVALID=1;
    #1;
    if (!(S_ARVALID && S_ARADDR==32'h10024 && M2_ARREADY)) begin
        $display("FAIL: M2 read request not selected"); errors=errors+1;
    end else $display("PASS: M2 read request selected");
    @(posedge ACLK);
    @(negedge ACLK); M2_ARVALID=0; M2_RREADY=1; S_RDATA=32'hDEADBEEF; S_RVALID=1;
    #1;
    if (!(M2_RVALID && !M1_RVALID && S_RREADY)) begin
        $display("FAIL: Read response not routed only to M2"); errors=errors+1;
    end else $display("PASS: Read response routed to M2 only");
    @(posedge ACLK);
    @(negedge ACLK); S_RVALID=0; M2_RREADY=0;

    if(errors==0) $display("PASS: ALL ARBITER TESTS COMPLETED");
    else $display("FAIL: %0d ARBITER TEST ERRORS",errors);
    #20 $finish;
end

initial begin
    #5000;
    $display("ERROR: TESTBENCH TIMEOUT");
    $finish;
end
endmodule
