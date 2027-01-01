`timescale 1ns / 1ps

module axi_to_ahb_converter (
    input wire ACLK,
    input wire ARESETn,

    input wire [31:0] S_AXI_AWADDR,
    input wire S_AXI_AWVALID,
    output reg S_AXI_AWREADY,

    input wire [31:0] S_AXI_WDATA,
    input wire [3:0] S_AXI_WSTRB,
    input wire S_AXI_WVALID,
    output reg S_AXI_WREADY,

    output reg [1:0] S_AXI_BRESP,
    output reg S_AXI_BVALID,
    input wire S_AXI_BREADY,

    input wire [31:0] S_AXI_ARADDR,
    input wire S_AXI_ARVALID,
    output reg S_AXI_ARREADY,

    output reg [31:0] S_AXI_RDATA,
    output reg [1:0] S_AXI_RRESP,
    output reg S_AXI_RVALID,
    input wire S_AXI_RREADY,

    output reg [31:0] HADDR,
    output reg [1:0] HTRANS,
    output reg HWRITE,
    output reg [2:0] HSIZE,
    output wire [2:0] HBURST,
    output reg [15:0] HWDATA,

    input wire [15:0] HRDATA0,
    input wire HREADY0,
    input wire HRESP0,

    input wire [15:0] HRDATA1,
    input wire HREADY1,
    input wire HRESP1,

    output reg HSEL0,
    output reg HSEL1
);

    localparam IDLE       = 3'd0;
    localparam WRITE_WAIT = 3'd1;
    localparam WRITE_LOW  = 3'd2;
    localparam WRITE_HIGH = 3'd3;
    localparam WRITE_RESP = 3'd4;
    localparam READ_LOW   = 3'd5;
    localparam READ_HIGH  = 3'd6;
    localparam READ_RESP  = 3'd7;

    reg [2:0] state;
    reg [31:0] saved_addr;
    reg [31:0] saved_wdata;
    reg [3:0] saved_wstrb;
    reg [15:0] read_low;
    reg error_seen;

    wire addr_in_slave0 = (HADDR <= 32'h0000FFFF);
    wire addr_in_slave1 = (HADDR >= 32'h00010000) &&
                          (HADDR <= 32'h0001FFFF);

    wire selected_ready = HSEL1 ? HREADY1 : HREADY0;
    wire selected_resp  = HSEL1 ? HRESP1  : HRESP0;
    wire [15:0] selected_rdata = HSEL1 ? HRDATA1 : HRDATA0;

    assign HBURST = 3'b000;

    always @(*) begin
        S_AXI_AWREADY = 1'b0;
        S_AXI_WREADY  = 1'b0;
        S_AXI_ARREADY = 1'b0;
        HSEL0 = 1'b0;
        HSEL1 = 1'b0;
        HTRANS = 2'b00;
        HWRITE = 1'b0;
        HSIZE  = 3'b001;
        HWDATA = 16'b0;

        case (state)
            IDLE: begin
                S_AXI_AWREADY = 1'b1;
                S_AXI_ARREADY = !S_AXI_AWVALID;
            end
            WRITE_WAIT: S_AXI_WREADY = 1'b1;
            WRITE_LOW: begin
                HTRANS = 2'b10;
                HWRITE = 1'b1;
                HWDATA = saved_wdata[15:0];
            end
            WRITE_HIGH: begin
                HTRANS = 2'b10;
                HWRITE = 1'b1;
                HWDATA = saved_wdata[31:16];
            end
            READ_LOW, READ_HIGH: begin
                HTRANS = 2'b10;
                HWRITE = 1'b0;
            end
            default: ;
        endcase

        if (HTRANS[1]) begin
            if (addr_in_slave0) HSEL0 = 1'b1;
            else if (addr_in_slave1) HSEL1 = 1'b1;
        end
    end

    always @(posedge ACLK or negedge ARESETn) begin
        if (!ARESETn) begin
            state        <= IDLE;
            saved_addr   <= 0;
            saved_wdata  <= 0;
            saved_wstrb  <= 0;
            read_low     <= 0;
            error_seen   <= 0;
            HADDR        <= 0;
            S_AXI_BRESP  <= 0;
            S_AXI_BVALID <= 0;
            S_AXI_RDATA  <= 0;
            S_AXI_RRESP  <= 0;
            S_AXI_RVALID <= 0;
        end else begin
            case (state)
                IDLE: begin
                    if (S_AXI_AWVALID && S_AXI_AWREADY) begin
                        saved_addr <= S_AXI_AWADDR;
                        HADDR <= {S_AXI_AWADDR[31:1], 1'b0};
                        error_seen <= 1'b0;
                        state <= WRITE_WAIT;
                    end else if (S_AXI_ARVALID && S_AXI_ARREADY) begin
                        saved_addr <= S_AXI_ARADDR;
                        HADDR <= {S_AXI_ARADDR[31:1], 1'b0};
                        error_seen <= 1'b0;
                        read_low <= 16'b0;
                        state <= READ_LOW;
                    end
                end

                WRITE_WAIT: begin
                    if (S_AXI_WVALID && S_AXI_WREADY) begin
                        saved_wdata <= S_AXI_WDATA;
                        saved_wstrb <= S_AXI_WSTRB;
                        state <= WRITE_LOW;
                    end
                end

                WRITE_LOW: begin
                    if (selected_ready) begin
                        if (selected_resp) error_seen <= 1'b1;
                        HADDR <= {saved_addr[31:1], 1'b0} + 32'd2;
                        state <= WRITE_HIGH;
                    end
                end

                WRITE_HIGH: begin
                    if (selected_ready) begin
                        if (selected_resp) error_seen <= 1'b1;
                        S_AXI_BRESP <= (error_seen || selected_resp) ? 2'b10 : 2'b00;
                        S_AXI_BVALID <= 1'b1;
                        state <= WRITE_RESP;
                    end
                end

                WRITE_RESP: begin
                    if (S_AXI_BVALID && S_AXI_BREADY) begin
                        S_AXI_BVALID <= 1'b0;
                        state <= IDLE;
                    end
                end

                READ_LOW: begin
                    if (selected_ready) begin
                        read_low <= selected_rdata;
                        if (selected_resp) error_seen <= 1'b1;
                        HADDR <= {saved_addr[31:1], 1'b0} + 32'd2;
                        state <= READ_HIGH;
                    end
                end

                READ_HIGH: begin
                    if (selected_ready) begin
                        S_AXI_RDATA <= {selected_rdata, read_low};
                        S_AXI_RRESP <= (error_seen || selected_resp) ? 2'b10 : 2'b00;
                        S_AXI_RVALID <= 1'b1;
                        state <= READ_RESP;
                    end
                end

                READ_RESP: begin
                    if (S_AXI_RVALID && S_AXI_RREADY) begin
                        S_AXI_RVALID <= 1'b0;
                        state <= IDLE;
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule
