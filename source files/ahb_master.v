`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 05.10.2026 06:47:29
// Design Name: 
// Module Name: ahb_master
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
`timescale 1ns/1ps

module ahb_master (

    input  wire        HCLK,
    input  wire        HRESETn,

    // User interface
    input  wire        start,
    input  wire        write_en,
    input  wire [31:0] addr,
    input  wire [31:0] wdata,

    // AHB response
    input  wire [31:0] HRDATA,
    input  wire        HREADY,
    input  wire        HRESP,

    // AHB master outputs
    output reg  [31:0] HADDR,
    output reg  [1:0]  HTRANS,
    output reg         HWRITE,
    output reg  [2:0]  HSIZE,
    output reg  [2:0]  HBURST,
    output reg  [31:0] HWDATA,

    // User response
    output reg  [31:0] rdata,
    output reg         done,
    output reg         error
);

    //==========================================================
    // HTRANS encoding
    //==========================================================

    localparam HTRANS_IDLE = 2'b00;
    localparam HTRANS_BUSY = 2'b01;
    localparam HTRANS_NSEQ = 2'b10;
    localparam HTRANS_SEQ  = 2'b11;


    //==========================================================
    // FSM states
    //==========================================================

    localparam S_IDLE = 2'b00;
    localparam S_ADDR = 2'b01;
    localparam S_DATA = 2'b10;

    reg [1:0] state;
    reg [1:0] next_state;


    //==========================================================
    // STATE REGISTER
    //==========================================================

    always @(posedge HCLK or negedge HRESETn) begin

        if (!HRESETn)
            state <= S_IDLE;
        else
            state <= next_state;

    end


    //==========================================================
    // NEXT STATE LOGIC
    //==========================================================

    always @(*) begin

        case (state)

            S_IDLE: begin

                if (start)
                    next_state = S_ADDR;
                else
                    next_state = S_IDLE;

            end


            S_ADDR: begin

                next_state = S_DATA;

            end


            S_DATA: begin

                if (HREADY)
                    next_state = S_IDLE;
                else
                    next_state = S_DATA;

            end


            default: begin

                next_state = S_IDLE;

            end

        endcase

    end


    //==========================================================
    // MASTER DATA/CONTROL REGISTERS
    //==========================================================

    always @(posedge HCLK or negedge HRESETn) begin

        if (!HRESETn) begin

            HADDR  <= 32'b0;
            HWRITE <= 1'b0;
            HSIZE  <= 3'b010;
            HBURST <= 3'b000;
            HWDATA <= 32'b0;

            rdata  <= 32'b0;
            done   <= 1'b0;
            error  <= 1'b0;

        end
        else begin

            // Default: one-cycle status pulses
            done  <= 1'b0;
            error <= 1'b0;


            //==================================================
            // Capture new application transaction
            //==================================================

            if (state == S_IDLE) begin

                if (start) begin

                    HADDR  <= addr;
                    HWRITE <= write_en;
                    HWDATA <= wdata;

                    // 32-bit transfer
                    HSIZE <= 3'b010;

                    // SINGLE transfer
                    HBURST <= 3'b000;

                end

            end


            //==================================================
            // DATA PHASE
            //==================================================

            else if (state == S_DATA) begin

                if (HREADY) begin

                    // READ
                    if (!HWRITE)
                        rdata <= HRDATA;

                    // ERROR response
                    if (HRESP)
                        error <= 1'b1;

                    // Transaction completed
                    done <= 1'b1;

                end

            end

        end

    end


    //==========================================================
    // HTRANS
    //
    // Address phase = NONSEQ
    // Otherwise = IDLE
    //==========================================================

    always @(*) begin

        case (state)

            S_IDLE: begin
                HTRANS = HTRANS_IDLE;
            end

            S_ADDR: begin
                HTRANS = HTRANS_NSEQ;
            end

            S_DATA: begin
                HTRANS = HTRANS_IDLE;
            end

            default: begin
                HTRANS = HTRANS_IDLE;
            end

        endcase

    end

endmodule