`timescale 1ns / 1ps

// Integrated two-master AXI4 to 16-bit AHB-Lite system.
// Address map: slave 0 = 0x00000000-0x0000FFFF
//             slave 1 = 0x00010000-0x0001FFFF
//
// Architecture note:
// axi_to_ahb_converter already acts as the AHB master and splits each
// 32-bit AXI transfer into two 16-bit AHB transfers. Therefore the separate
// ahb_master and data_width_adapter modules are not instantiated in this
// datapath; adding them in series would duplicate those functions.

module axi_ahb_top (
    input wire HCLK,
    input wire HRESETn,

    output wire [31:0] HADDR,
    output wire [1:0]  HTRANS,
    output wire        HWRITE,
    output wire [2:0]  HSIZE,
    output wire [2:0]  HBURST,
    output wire [15:0] HWDATA,
    output wire        HSEL0,
    output wire        HSEL1,

    output wire        ACTIVE_MASTER,
    output wire        TRANSACTION_BUSY,
    output wire [1:0]  TRACKED_MASTER_ID,
    output wire        TRACKER_FULL,
    output wire        TRACKER_EMPTY
);

    // AXI master 1
    wire [31:0] m1_awaddr, m1_araddr, m1_wdata, m1_rdata;
    wire [3:0] m1_wstrb;
    wire [1:0] m1_bresp, m1_rresp;
    wire m1_awvalid, m1_awready, m1_wvalid, m1_wready;
    wire m1_bvalid, m1_bready, m1_arvalid, m1_arready;
    wire m1_rvalid, m1_rready;

    // AXI master 2
    wire [31:0] m2_awaddr, m2_araddr, m2_wdata, m2_rdata;
    wire [3:0] m2_wstrb;
    wire [1:0] m2_bresp, m2_rresp;
    wire m2_awvalid, m2_awready, m2_wvalid, m2_wready;
    wire m2_bvalid, m2_bready, m2_arvalid, m2_arready;
    wire m2_rvalid, m2_rready;

    // Arbiter downstream AXI interface
    wire [31:0] s_awaddr, s_araddr, s_wdata, s_rdata;
    wire [3:0] s_wstrb;
    wire [1:0] s_bresp, s_rresp;
    wire s_awvalid, s_awready, s_wvalid, s_wready;
    wire s_bvalid, s_bready, s_arvalid, s_arready;
    wire s_rvalid, s_rready;

    axi_master_1 #(.ADDR_WIDTH(32), .DATA_WIDTH(32)) u_axi_master_1 (
        .ACLK(HCLK), .ARESETn(HRESETn),
        .M_AXI_AWADDR(m1_awaddr), .M_AXI_AWVALID(m1_awvalid), .M_AXI_AWREADY(m1_awready),
        .M_AXI_WDATA(m1_wdata), .M_AXI_WSTRB(m1_wstrb), .M_AXI_WVALID(m1_wvalid), .M_AXI_WREADY(m1_wready),
        .M_AXI_BRESP(m1_bresp), .M_AXI_BVALID(m1_bvalid), .M_AXI_BREADY(m1_bready),
        .M_AXI_ARADDR(m1_araddr), .M_AXI_ARVALID(m1_arvalid), .M_AXI_ARREADY(m1_arready),
        .M_AXI_RDATA(m1_rdata), .M_AXI_RRESP(m1_rresp), .M_AXI_RVALID(m1_rvalid), .M_AXI_RREADY(m1_rready)
    );

    axi_master_2 #(.ADDR_WIDTH(32), .DATA_WIDTH(32)) u_axi_master_2 (
        .ACLK(HCLK), .ARESETn(HRESETn),
        .M_AXI_AWADDR(m2_awaddr), .M_AXI_AWVALID(m2_awvalid), .M_AXI_AWREADY(m2_awready),
        .M_AXI_WDATA(m2_wdata), .M_AXI_WSTRB(m2_wstrb), .M_AXI_WVALID(m2_wvalid), .M_AXI_WREADY(m2_wready),
        .M_AXI_BRESP(m2_bresp), .M_AXI_BVALID(m2_bvalid), .M_AXI_BREADY(m2_bready),
        .M_AXI_ARADDR(m2_araddr), .M_AXI_ARVALID(m2_arvalid), .M_AXI_ARREADY(m2_arready),
        .M_AXI_RDATA(m2_rdata), .M_AXI_RRESP(m2_rresp), .M_AXI_RVALID(m2_rvalid), .M_AXI_RREADY(m2_rready)
    );

    axi_arbiter #(.ADDR_WIDTH(32), .DATA_WIDTH(32)) u_axi_arbiter (
        .ACLK(HCLK), .ARESETn(HRESETn),
        .M1_AWADDR(m1_awaddr), .M1_AWVALID(m1_awvalid), .M1_AWREADY(m1_awready),
        .M1_WDATA(m1_wdata), .M1_WSTRB(m1_wstrb), .M1_WVALID(m1_wvalid), .M1_WREADY(m1_wready),
        .M1_BRESP(m1_bresp), .M1_BVALID(m1_bvalid), .M1_BREADY(m1_bready),
        .M1_ARADDR(m1_araddr), .M1_ARVALID(m1_arvalid), .M1_ARREADY(m1_arready),
        .M1_RDATA(m1_rdata), .M1_RRESP(m1_rresp), .M1_RVALID(m1_rvalid), .M1_RREADY(m1_rready),
        .M2_AWADDR(m2_awaddr), .M2_AWVALID(m2_awvalid), .M2_AWREADY(m2_awready),
        .M2_WDATA(m2_wdata), .M2_WSTRB(m2_wstrb), .M2_WVALID(m2_wvalid), .M2_WREADY(m2_wready),
        .M2_BRESP(m2_bresp), .M2_BVALID(m2_bvalid), .M2_BREADY(m2_bready),
        .M2_ARADDR(m2_araddr), .M2_ARVALID(m2_arvalid), .M2_ARREADY(m2_arready),
        .M2_RDATA(m2_rdata), .M2_RRESP(m2_rresp), .M2_RVALID(m2_rvalid), .M2_RREADY(m2_rready),
        .S_AWADDR(s_awaddr), .S_AWVALID(s_awvalid), .S_AWREADY(s_awready),
        .S_WDATA(s_wdata), .S_WSTRB(s_wstrb), .S_WVALID(s_wvalid), .S_WREADY(s_wready),
        .S_BRESP(s_bresp), .S_BVALID(s_bvalid), .S_BREADY(s_bready),
        .S_ARADDR(s_araddr), .S_ARVALID(s_arvalid), .S_ARREADY(s_arready),
        .S_RDATA(s_rdata), .S_RRESP(s_rresp), .S_RVALID(s_rvalid), .S_RREADY(s_rready),
        .ACTIVE_MASTER(ACTIVE_MASTER), .BUSY(TRANSACTION_BUSY)
    );

    // AXI-to-AHB bridge. Its internal HSEL outputs are left unused because
    // the standalone address_decoder below supplies the slave select signals.
    wire [15:0] hrdata0, hrdata1;
    wire hready0, hready1, hresp0, hresp1;
    wire converter_hsel0_unused, converter_hsel1_unused;

    axi_to_ahb_converter u_axi_to_ahb_converter (
        .ACLK(HCLK), .ARESETn(HRESETn),
        .S_AXI_AWADDR(s_awaddr), .S_AXI_AWVALID(s_awvalid), .S_AXI_AWREADY(s_awready),
        .S_AXI_WDATA(s_wdata), .S_AXI_WSTRB(s_wstrb), .S_AXI_WVALID(s_wvalid), .S_AXI_WREADY(s_wready),
        .S_AXI_BRESP(s_bresp), .S_AXI_BVALID(s_bvalid), .S_AXI_BREADY(s_bready),
        .S_AXI_ARADDR(s_araddr), .S_AXI_ARVALID(s_arvalid), .S_AXI_ARREADY(s_arready),
        .S_AXI_RDATA(s_rdata), .S_AXI_RRESP(s_rresp), .S_AXI_RVALID(s_rvalid), .S_AXI_RREADY(s_rready),
        .HADDR(HADDR), .HTRANS(HTRANS), .HWRITE(HWRITE), .HSIZE(HSIZE), .HBURST(HBURST), .HWDATA(HWDATA),
        .HRDATA0(hrdata0), .HREADY0(hready0), .HRESP0(hresp0),
        .HRDATA1(hrdata1), .HREADY1(hready1), .HRESP1(hresp1),
        .HSEL0(converter_hsel0_unused), .HSEL1(converter_hsel1_unused)
    );

    // Standalone address decoder drives the two AHB slave selects.
    address_decoder u_address_decoder (
        .axi_addr(HADDR), .HSEL0(HSEL0), .HSEL1(HSEL1)
    );

    // Two AHB slaves. Their RTL has a 32-bit HWDATA port; the bridge's
    // 16-bit write-data bus is extended, and HSIZE=001 selects the halfword.
    wire [31:0] slave0_hrdata, slave1_hrdata;

    ahb_slave u_ahb_slave_0 (
        .HCLK(HCLK), .HRESETn(HRESETn), .HSEL(HSEL0),
        .HADDR(HADDR), .HTRANS(HTRANS), .HWRITE(HWRITE),
        .HSIZE(HSIZE), .HBURST(HBURST), .HWDATA({16'b0, HWDATA}),
        .HRDATA(slave0_hrdata), .HREADYOUT(hready0), .HRESP(hresp0)
    );

    ahb_slave u_ahb_slave_1 (
        .HCLK(HCLK), .HRESETn(HRESETn), .HSEL(HSEL1),
        .HADDR(HADDR), .HTRANS(HTRANS), .HWRITE(HWRITE),
        .HSIZE(HSIZE), .HBURST(HBURST), .HWDATA({16'b0, HWDATA}),
        .HRDATA(slave1_hrdata), .HREADYOUT(hready1), .HRESP(hresp1)
    );

    assign hrdata0 = slave0_hrdata[15:0];
    assign hrdata1 = slave1_hrdata[15:0];

    // Track which AXI master launched the single outstanding transaction.
    // This arbiter serializes transactions, so only one tracker entry is
    // expected to be active at a time.
    wire tracker_req_accept = (s_awvalid && s_awready) || (s_arvalid && s_arready);
    wire tracker_resp_done  = (s_bvalid && s_bready) || (s_rvalid && s_rready);

    outstanding_tracker #(.ID_WIDTH(2), .DEPTH(4)) u_outstanding_tracker (
        .clk(HCLK), .reset(~HRESETn),
        .req_accept(tracker_req_accept),
        .req_master_id({1'b0, ACTIVE_MASTER}),
        .resp_done(tracker_resp_done),
        .resp_master_id(TRACKED_MASTER_ID),
        .full(TRACKER_FULL), .empty(TRACKER_EMPTY)
    );

endmodule
