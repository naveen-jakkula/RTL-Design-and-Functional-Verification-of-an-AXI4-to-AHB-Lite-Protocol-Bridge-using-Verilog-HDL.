`timescale 1ns / 1ps

module tb_axi_to_ahb_converter;

    reg ACLK;
    reg ARESETn;

    reg [31:0] S_AXI_AWADDR;
    reg S_AXI_AWVALID;
    wire S_AXI_AWREADY;
    reg [31:0] S_AXI_WDATA;
    reg [3:0] S_AXI_WSTRB;
    reg S_AXI_WVALID;
    wire S_AXI_WREADY;
    wire [1:0] S_AXI_BRESP;
    wire S_AXI_BVALID;
    reg S_AXI_BREADY;

    reg [31:0] S_AXI_ARADDR;
    reg S_AXI_ARVALID;
    wire S_AXI_ARREADY;
    wire [31:0] S_AXI_RDATA;
    wire [1:0] S_AXI_RRESP;
    wire S_AXI_RVALID;
    reg S_AXI_RREADY;

    wire [31:0] HADDR;
    wire [1:0] HTRANS;
    wire HWRITE;
    wire [2:0] HSIZE;
    wire [2:0] HBURST;
    wire [15:0] HWDATA;

    wire [15:0] HRDATA0, HRDATA1;
    wire HREADY0, HREADY1, HRESP0, HRESP1;
    wire HSEL0, HSEL1;

    reg [15:0] mem0 [0:32767];
    reg [15:0] mem1 [0:32767];
    integer i;
    integer errors;

    assign HREADY0 = 1'b1;
    assign HREADY1 = 1'b1;
    assign HRESP0  = 1'b0;
    assign HRESP1  = 1'b0;
    assign HRDATA0 = mem0[HADDR[15:1]];
    assign HRDATA1 = mem1[HADDR[16:1] - 16'h8000];

    axi_to_ahb_converter DUT (
        .ACLK(ACLK), .ARESETn(ARESETn),
        .S_AXI_AWADDR(S_AXI_AWADDR), .S_AXI_AWVALID(S_AXI_AWVALID),
        .S_AXI_AWREADY(S_AXI_AWREADY),
        .S_AXI_WDATA(S_AXI_WDATA), .S_AXI_WSTRB(S_AXI_WSTRB),
        .S_AXI_WVALID(S_AXI_WVALID), .S_AXI_WREADY(S_AXI_WREADY),
        .S_AXI_BRESP(S_AXI_BRESP), .S_AXI_BVALID(S_AXI_BVALID),
        .S_AXI_BREADY(S_AXI_BREADY),
        .S_AXI_ARADDR(S_AXI_ARADDR), .S_AXI_ARVALID(S_AXI_ARVALID),
        .S_AXI_ARREADY(S_AXI_ARREADY),
        .S_AXI_RDATA(S_AXI_RDATA), .S_AXI_RRESP(S_AXI_RRESP),
        .S_AXI_RVALID(S_AXI_RVALID), .S_AXI_RREADY(S_AXI_RREADY),
        .HADDR(HADDR), .HTRANS(HTRANS), .HWRITE(HWRITE),
        .HSIZE(HSIZE), .HBURST(HBURST), .HWDATA(HWDATA),
        .HRDATA0(HRDATA0), .HREADY0(HREADY0), .HRESP0(HRESP0),
        .HRDATA1(HRDATA1), .HREADY1(HREADY1), .HRESP1(HRESP1),
        .HSEL0(HSEL0), .HSEL1(HSEL1)
    );

    initial begin
        ACLK = 1'b0;
        forever #5 ACLK = ~ACLK;
    end

    // AHB memory model: one 16-bit memory location per halfword address.
    always @(posedge ACLK) begin
        if (ARESETn && HTRANS[1] && HWRITE) begin
            if (HSEL0)
                mem0[HADDR[15:1]] <= HWDATA;
            else if (HSEL1)
                mem1[HADDR[16:1] - 16'h8000] <= HWDATA;
        end
    end

    task axi_write;
        input [31:0] addr;
        input [31:0] data;
        begin
            @(negedge ACLK);
            S_AXI_AWADDR = addr;
            S_AXI_AWVALID = 1'b1;
            @(posedge ACLK);
            while (S_AXI_AWREADY !== 1'b1)
                @(posedge ACLK);
            @(negedge ACLK);
            S_AXI_AWVALID = 1'b0;

            S_AXI_WDATA = data;
            S_AXI_WSTRB = 4'b1111;
            S_AXI_WVALID = 1'b1;
            @(posedge ACLK);
            while (S_AXI_WREADY !== 1'b1)
                @(posedge ACLK);
            @(negedge ACLK);
            S_AXI_WVALID = 1'b0;
            S_AXI_BREADY = 1'b1;

            while (S_AXI_BVALID !== 1'b1)
                @(posedge ACLK);
            if (S_AXI_BRESP !== 2'b00) begin
                $display("ERROR: Write response at %h = %b", addr, S_AXI_BRESP);
                errors = errors + 1;
            end
            @(negedge ACLK);
            S_AXI_BREADY = 1'b0;
            $display("Write transaction completed at address %h", addr);
        end
    endtask

    task axi_read_check;
        input [31:0] addr;
        input [31:0] expected;
        begin
            @(negedge ACLK);
            S_AXI_ARADDR = addr;
            S_AXI_ARVALID = 1'b1;
            @(posedge ACLK);
            while (S_AXI_ARREADY !== 1'b1)
                @(posedge ACLK);
            @(negedge ACLK);
            S_AXI_ARVALID = 1'b0;
            S_AXI_RREADY = 1'b1;

            while (S_AXI_RVALID !== 1'b1)
                @(posedge ACLK);
            #1;
            if (S_AXI_RDATA !== expected) begin
                $display("ERROR: Read %h got %h expected %h",
                         addr, S_AXI_RDATA, expected);
                errors = errors + 1;
            end else begin
                $display("PASS: Read %h returned %h", addr, S_AXI_RDATA);
            end
            @(negedge ACLK);
            S_AXI_RREADY = 1'b0;
        end
    endtask

    initial begin
        errors = 0;
        ARESETn = 1'b0;
        S_AXI_AWADDR = 0; S_AXI_AWVALID = 0;
        S_AXI_WDATA = 0; S_AXI_WSTRB = 0; S_AXI_WVALID = 0;
        S_AXI_BREADY = 0;
        S_AXI_ARADDR = 0; S_AXI_ARVALID = 0; S_AXI_RREADY = 0;

        for (i = 0; i < 32768; i = i + 1) begin
            mem0[i] = 0;
            mem1[i] = 0;
        end

        repeat (4) @(posedge ACLK);
        @(negedge ACLK);
        ARESETn = 1'b1;

        $display("Starting AXI-to-AHB converter test");

        axi_write(32'h00000010, 32'h12345678);
        axi_read_check(32'h00000010, 32'h12345678);

        axi_write(32'h00010020, 32'hAABBCCDD);
        axi_read_check(32'h00010020, 32'hAABBCCDD);

        if (errors == 0)
            $display("PASS: AXI-to-AHB converter test completed.");
        else
            $display("FAIL: %0d error(s) detected.", errors);

        #20;
        $finish;
    end

    initial begin
        #10000;
        $display("ERROR: Testbench timeout.");
        $finish;
    end

endmodule
