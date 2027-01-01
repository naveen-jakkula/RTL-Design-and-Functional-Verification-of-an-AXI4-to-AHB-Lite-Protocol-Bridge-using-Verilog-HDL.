`timescale 1ns / 1ps

module axi_master_2 #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
)(
    input wire ACLK,
    input wire ARESETn,

    output reg [ADDR_WIDTH-1:0] M_AXI_AWADDR,
    output reg M_AXI_AWVALID,
    input wire M_AXI_AWREADY,

    output reg [DATA_WIDTH-1:0] M_AXI_WDATA,
    output reg [DATA_WIDTH/8-1:0] M_AXI_WSTRB,
    output reg M_AXI_WVALID,
    input wire M_AXI_WREADY,

    input wire [1:0] M_AXI_BRESP,
    input wire M_AXI_BVALID,
    output reg M_AXI_BREADY,

    output reg [ADDR_WIDTH-1:0] M_AXI_ARADDR,
    output reg M_AXI_ARVALID,
    input wire M_AXI_ARREADY,

    input wire [DATA_WIDTH-1:0] M_AXI_RDATA,
    input wire [1:0] M_AXI_RRESP,
    input wire M_AXI_RVALID,
    output reg M_AXI_RREADY
);

reg [2:0] state;

localparam IDLE   = 3'd0;
localparam W_ADDR = 3'd1;
localparam W_DATA = 3'd2;
localparam W_RESP = 3'd3;
localparam R_ADDR = 3'd4;
localparam R_DATA = 3'd5;
localparam DONE   = 3'd6;

always @(posedge ACLK or negedge ARESETn) begin
    if (!ARESETn) begin
        state <= IDLE;
        M_AXI_AWADDR  <= 0;
        M_AXI_AWVALID <= 0;
        M_AXI_WDATA   <= 0;
        M_AXI_WSTRB   <= 0;
        M_AXI_WVALID  <= 0;
        M_AXI_BREADY  <= 0;
        M_AXI_ARADDR  <= 0;
        M_AXI_ARVALID <= 0;
        M_AXI_RREADY  <= 0;
    end
    else begin
        case (state)

            IDLE: begin
                M_AXI_AWADDR  <= 32'h00010010;
                M_AXI_AWVALID <= 1'b1;
                state <= W_ADDR;
            end

            W_ADDR: begin
                if (M_AXI_AWVALID && M_AXI_AWREADY) begin
                    M_AXI_AWVALID <= 0;
                    M_AXI_WDATA  <= 32'hAABBCCDD;
                    M_AXI_WSTRB  <= 4'b1111;
                    M_AXI_WVALID <= 1;
                    state <= W_DATA;
                end
            end

            W_DATA: begin
                if (M_AXI_WVALID && M_AXI_WREADY) begin
                    M_AXI_WVALID <= 0;
                    M_AXI_BREADY <= 1;
                    state <= W_RESP;
                end
            end

            W_RESP: begin
                if (M_AXI_BVALID && M_AXI_BREADY) begin
                    M_AXI_BREADY <= 0;
                    M_AXI_ARADDR  <= 32'h00010010;
                    M_AXI_ARVALID <= 1;
                    state <= R_ADDR;
                end
            end

            R_ADDR: begin
                if (M_AXI_ARVALID && M_AXI_ARREADY) begin
                    M_AXI_ARVALID <= 0;
                    M_AXI_RREADY <= 1;
                    state <= R_DATA;
                end
            end

            R_DATA: begin
                if (M_AXI_RVALID && M_AXI_RREADY) begin
                    M_AXI_RREADY <= 0;
                    state <= DONE;
                end
            end

            DONE: begin
                state <= DONE;
            end

            default: begin
                state <= IDLE;
            end

        endcase
    end
end

endmodule