`timescale 1ns / 1ps

// Two-master, single-downstream AXI transaction arbiter.
// Supports one outstanding transaction at a time.
// Arbitration is round-robin between complete read/write transactions.
// Write ownership is retained from AW acceptance through B response.
// Read ownership is retained from AR acceptance through R response.
module axi_arbiter #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
)(
    input  wire ACLK,
    input  wire ARESETn,

    // Master 1 AXI interface
    input  wire [ADDR_WIDTH-1:0] M1_AWADDR,
    input  wire M1_AWVALID,
    output wire M1_AWREADY,
    input  wire [DATA_WIDTH-1:0] M1_WDATA,
    input  wire [DATA_WIDTH/8-1:0] M1_WSTRB,
    input  wire M1_WVALID,
    output wire M1_WREADY,
    output wire [1:0] M1_BRESP,
    output wire M1_BVALID,
    input  wire M1_BREADY,
    input  wire [ADDR_WIDTH-1:0] M1_ARADDR,
    input  wire M1_ARVALID,
    output wire M1_ARREADY,
    output wire [DATA_WIDTH-1:0] M1_RDATA,
    output wire [1:0] M1_RRESP,
    output wire M1_RVALID,
    input  wire M1_RREADY,

    // Master 2 AXI interface
    input  wire [ADDR_WIDTH-1:0] M2_AWADDR,
    input  wire M2_AWVALID,
    output wire M2_AWREADY,
    input  wire [DATA_WIDTH-1:0] M2_WDATA,
    input  wire [DATA_WIDTH/8-1:0] M2_WSTRB,
    input  wire M2_WVALID,
    output wire M2_WREADY,
    output wire [1:0] M2_BRESP,
    output wire M2_BVALID,
    input  wire M2_BREADY,
    input  wire [ADDR_WIDTH-1:0] M2_ARADDR,
    input  wire M2_ARVALID,
    output wire M2_ARREADY,
    output wire [DATA_WIDTH-1:0] M2_RDATA,
    output wire [1:0] M2_RRESP,
    output wire M2_RVALID,
    input  wire M2_RREADY,

    // Downstream AXI interface
    output wire [ADDR_WIDTH-1:0] S_AWADDR,
    output wire S_AWVALID,
    input  wire S_AWREADY,
    output wire [DATA_WIDTH-1:0] S_WDATA,
    output wire [DATA_WIDTH/8-1:0] S_WSTRB,
    output wire S_WVALID,
    input  wire S_WREADY,
    input  wire [1:0] S_BRESP,
    input  wire S_BVALID,
    output wire S_BREADY,
    output wire [ADDR_WIDTH-1:0] S_ARADDR,
    output wire S_ARVALID,
    input  wire S_ARREADY,
    input  wire [DATA_WIDTH-1:0] S_RDATA,
    input  wire [1:0] S_RRESP,
    input  wire S_RVALID,
    output wire S_RREADY,

    output wire ACTIVE_MASTER, // 0 = M1, 1 = M2
    output wire BUSY
);

    localparam IDLE = 2'd0, WRITE = 2'd1, READ = 2'd2;
    reg [1:0] state;
    reg owner;
    reg priority;

    wire req1 = M1_AWVALID | M1_ARVALID;
    wire req2 = M2_AWVALID | M2_ARVALID;

    // Select only while idle. If both request, use round-robin priority.
    wire grant = (req1 && req2) ? priority :
                 req2             ? 1'b1 :
                 req1             ? 1'b0 : priority;

    wire selected = (state == IDLE) ? grant : owner;

    assign ACTIVE_MASTER = selected;
    assign BUSY = (state != IDLE);

    // Downstream address/data multiplexers
    assign S_AWADDR  = selected ? M2_AWADDR  : M1_AWADDR;
    assign S_AWVALID = (state == IDLE) && (selected ? M2_AWVALID : M1_AWVALID);
    assign S_WDATA   = owner ? M2_WDATA : M1_WDATA;
    assign S_WSTRB   = owner ? M2_WSTRB : M1_WSTRB;
    assign S_WVALID  = (state == WRITE) && (owner ? M2_WVALID : M1_WVALID);
    assign S_ARADDR  = selected ? M2_ARADDR : M1_ARADDR;
    assign S_ARVALID = (state == IDLE) && (selected ? M2_ARVALID : M1_ARVALID);

    // Ready routed only to granted master
    assign M1_AWREADY = !selected && (state == IDLE) && S_AWREADY;
    assign M2_AWREADY =  selected && (state == IDLE) && S_AWREADY;
    assign M1_WREADY  = !owner && (state == WRITE) && S_WREADY;
    assign M2_WREADY  =  owner && (state == WRITE) && S_WREADY;
    assign M1_ARREADY = !selected && (state == IDLE) && S_ARREADY;
    assign M2_ARREADY =  selected && (state == IDLE) && S_ARREADY;

    // Responses routed only to transaction owner
    assign M1_BRESP  = S_BRESP;
    assign M2_BRESP  = S_BRESP;
    assign M1_BVALID = (state == WRITE) && !owner && S_BVALID;
    assign M2_BVALID = (state == WRITE) &&  owner && S_BVALID;
    assign S_BREADY  = (state == WRITE) && (owner ? M2_BREADY : M1_BREADY);

    assign M1_RDATA  = S_RDATA;
    assign M2_RDATA  = S_RDATA;
    assign M1_RRESP  = S_RRESP;
    assign M2_RRESP  = S_RRESP;
    assign M1_RVALID = (state == READ) && !owner && S_RVALID;
    assign M2_RVALID = (state == READ) &&  owner && S_RVALID;
    assign S_RREADY  = (state == READ) && (owner ? M2_RREADY : M1_RREADY);

    always @(posedge ACLK or negedge ARESETn) begin
        if (!ARESETn) begin
            state    <= IDLE;
            owner    <= 1'b0;
            priority <= 1'b0;
        end else begin
            case (state)
                IDLE: begin
                    if (S_AWVALID && S_AWREADY) begin
                        owner <= selected;
                        state <= WRITE;
                    end else if (S_ARVALID && S_ARREADY) begin
                        owner <= selected;
                        state <= READ;
                    end
                end

                WRITE: begin
                    // Retain ownership through AW, W and B phases.
                    if (S_BVALID && S_BREADY) begin
                        state    <= IDLE;
                        priority <= ~owner;
                    end
                end

                READ: begin
                    if (S_RVALID && S_RREADY) begin
                        state    <= IDLE;
                        priority <= ~owner;
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule
