`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 15.12.2026 15:40:29
// Design Name: 
// Module Name: axi_master_1
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


`timescale 1ns / 1ps

module axi_master_1 #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
)(
    input  wire                     ACLK,
    input  wire                     ARESETn,

    //================================================
    // WRITE ADDRESS CHANNEL
    //================================================
    output reg [ADDR_WIDTH-1:0]     M_AXI_AWADDR,
    output reg                      M_AXI_AWVALID,
    input  wire                     M_AXI_AWREADY,

    //================================================
    // WRITE DATA CHANNEL
    //================================================
    output reg [DATA_WIDTH-1:0]     M_AXI_WDATA,
    output reg [DATA_WIDTH/8-1:0]   M_AXI_WSTRB,
    output reg                      M_AXI_WVALID,
    input  wire                     M_AXI_WREADY,

    //================================================
    // WRITE RESPONSE CHANNEL
    //================================================
    input  wire [1:0]               M_AXI_BRESP,
    input  wire                     M_AXI_BVALID,
    output reg                      M_AXI_BREADY,

    //================================================
    // READ ADDRESS CHANNEL
    //================================================
    output reg [ADDR_WIDTH-1:0]     M_AXI_ARADDR,
    output reg                      M_AXI_ARVALID,
    input  wire                     M_AXI_ARREADY,

    //================================================
    // READ DATA CHANNEL
    //================================================
    input  wire [DATA_WIDTH-1:0]     M_AXI_RDATA,
    input  wire [1:0]               M_AXI_RRESP,
    input  wire                     M_AXI_RVALID,
    output reg                      M_AXI_RREADY
);

    //================================================
    // STATE MACHINE
    //================================================

    reg [2:0] state;

    localparam IDLE    = 3'd0;
    localparam W_ADDR  = 3'd1;
    localparam W_DATA  = 3'd2;
    localparam W_RESP  = 3'd3;
    localparam R_ADDR  = 3'd4;
    localparam R_DATA  = 3'd5;
    localparam DONE    = 3'd6;


    //================================================
    // AXI MASTER FSM
    //================================================

    always @(posedge ACLK or negedge ARESETn) begin

        if (!ARESETn) begin

            state <= IDLE;

            M_AXI_AWADDR  <= 32'h00000000;
            M_AXI_AWVALID <= 1'b0;

            M_AXI_WDATA   <= 32'h00000000;
            M_AXI_WSTRB   <= 4'b0000;
            M_AXI_WVALID  <= 1'b0;

            M_AXI_BREADY  <= 1'b0;

            M_AXI_ARADDR  <= 32'h00000000;
            M_AXI_ARVALID <= 1'b0;

            M_AXI_RREADY  <= 1'b0;

        end

        else begin

            case (state)

                //================================================
                // START WRITE
                //================================================

                IDLE: begin

                    M_AXI_AWADDR  <= 32'h00000010;
                    M_AXI_AWVALID <= 1'b1;

                    state <= W_ADDR;

                end


                //================================================
                // WRITE ADDRESS
                //================================================

                W_ADDR: begin

                    if (M_AXI_AWVALID && M_AXI_AWREADY) begin

                        M_AXI_AWVALID <= 1'b0;

                        M_AXI_WDATA   <= 32'h12345678;
                        M_AXI_WSTRB   <= 4'b1111;
                        M_AXI_WVALID  <= 1'b1;

                        state <= W_DATA;

                    end

                end


                //================================================
                // WRITE DATA
                //================================================

                W_DATA: begin

                    if (M_AXI_WVALID && M_AXI_WREADY) begin

                        M_AXI_WVALID <= 1'b0;
                        M_AXI_BREADY <= 1'b1;

                        state <= W_RESP;

                    end

                end


                //================================================
                // WRITE RESPONSE
                //================================================

                W_RESP: begin

                    if (M_AXI_BVALID && M_AXI_BREADY) begin

                        M_AXI_BREADY <= 1'b0;

                        // Start READ only after WRITE completes
                        M_AXI_ARADDR  <= 32'h00000010;
                        M_AXI_ARVALID <= 1'b1;

                        state <= R_ADDR;

                    end

                end


                //================================================
                // READ ADDRESS
                //================================================

                R_ADDR: begin

                    if (M_AXI_ARVALID && M_AXI_ARREADY) begin

                        M_AXI_ARVALID <= 1'b0;
                        M_AXI_RREADY  <= 1'b1;

                        state <= R_DATA;

                    end

                end


                //================================================
                // READ DATA
                //================================================

                R_DATA: begin

                    if (M_AXI_RVALID && M_AXI_RREADY) begin

                        $display(
                            "AXI READ DATA = %h",
                            M_AXI_RDATA
                        );

                        M_AXI_RREADY <= 1'b0;

                        state <= DONE;

                    end

                end


                //================================================
                // DONE
                //================================================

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