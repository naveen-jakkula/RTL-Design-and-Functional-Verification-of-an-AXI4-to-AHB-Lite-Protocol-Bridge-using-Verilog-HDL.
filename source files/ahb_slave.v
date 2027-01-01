`timescale 1ns / 1ps

module ahb_slave (
    input  wire        HCLK,
    input  wire        HRESETn,
    input  wire        HSEL,
    input  wire [31:0] HADDR,
    input  wire [1:0]  HTRANS,
    input  wire        HWRITE,
    input  wire [2:0]  HSIZE,
    input  wire [2:0]  HBURST,
    input  wire [31:0] HWDATA,
    output reg  [31:0] HRDATA,
    output wire        HREADYOUT,
    output wire        HRESP
);

    // 256 x 32-bit memory. Each word contains two 16-bit halves.
    reg [31:0] memory [0:255];
    integer i;

    assign HREADYOUT = 1'b1;
    assign HRESP     = 1'b0;

    // Write on an accepted AHB transfer. HADDR[1] selects the
    // lower or upper 16-bit half for a 16-bit transfer.
    always @(posedge HCLK or negedge HRESETn) begin
        if (!HRESETn) begin
            for (i = 0; i < 256; i = i + 1)
                memory[i] <= 32'b0;
        end else if (HSEL && HTRANS[1] && HREADYOUT && HWRITE) begin
            case (HSIZE)
                3'b000: begin // 8-bit transfer
                    case (HADDR[1:0])
                        2'b00: memory[HADDR[9:2]][7:0]   <= HWDATA[7:0];
                        2'b01: memory[HADDR[9:2]][15:8]  <= HWDATA[7:0];
                        2'b10: memory[HADDR[9:2]][23:16] <= HWDATA[7:0];
                        2'b11: memory[HADDR[9:2]][31:24] <= HWDATA[7:0];
                    endcase
                end
                3'b001: begin // 16-bit transfer
                    if (HADDR[1] == 1'b0)
                        memory[HADDR[9:2]][15:0]  <= HWDATA[15:0];
                    else
                        memory[HADDR[9:2]][31:16] <= HWDATA[15:0];
                end
                3'b010: begin // 32-bit transfer
                    memory[HADDR[9:2]] <= HWDATA;
                end
                default: ; // Unsupported transfer size: no write
            endcase
        end
    end

    // Combinational read data for the currently addressed transfer.
    // The converter samples the low half, increments HADDR by 2,
    // then samples the high half on the following AHB transfer.
    always @(*) begin
        HRDATA = 32'b0;
        if (HSEL && HTRANS[1] && !HWRITE) begin
            case (HSIZE)
                3'b000: begin
                    case (HADDR[1:0])
                        2'b00: HRDATA = {24'b0, memory[HADDR[9:2]][7:0]};
                        2'b01: HRDATA = {24'b0, memory[HADDR[9:2]][15:8]};
                        2'b10: HRDATA = {24'b0, memory[HADDR[9:2]][23:16]};
                        2'b11: HRDATA = {24'b0, memory[HADDR[9:2]][31:24]};
                    endcase
                end
                3'b001: begin
                    if (HADDR[1] == 1'b0)
                        HRDATA = {16'b0, memory[HADDR[9:2]][15:0]};
                    else
                        HRDATA = {16'b0, memory[HADDR[9:2]][31:16]};
                end
                3'b010: HRDATA = memory[HADDR[9:2]];
                default: HRDATA = 32'b0;
            endcase
        end
    end

endmodule
