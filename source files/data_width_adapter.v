module data_width_adapter (
    input  wire        clk,
    input  wire        reset,
    input  wire        start,

    input  wire        axi_write,
    input  wire [31:0] axi_wdata,
    input  wire [3:0]  axi_wstrb,
    input  wire [31:0] axi_rdata,

    output reg  [15:0] ahb_wdata,
    output reg  [1:0]  ahb_wstrb,
    output reg         ahb_write,
    output reg         ahb_valid,

    input  wire        ahb_ready,
    input  wire [15:0] ahb_rdata,

    output reg  [31:0] axi_rdata_out,
    output reg         done
);

    reg [31:0] write_buffer;
    reg [31:0] read_buffer;
    reg [3:0]  strobe_buffer;
    reg        half;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            write_buffer  <= 32'b0;
            read_buffer   <= 32'b0;
            strobe_buffer <= 4'b0;
            half          <= 1'b0;
            ahb_wdata     <= 16'b0;
            ahb_wstrb     <= 2'b0;
            ahb_write     <= 1'b0;
            ahb_valid     <= 1'b0;
            axi_rdata_out <= 32'b0;
            done          <= 1'b0;
        end else begin
            done <= 1'b0;

            if (start && !ahb_valid) begin
                write_buffer  <= axi_wdata;
                strobe_buffer <= axi_wstrb;
                read_buffer   <= 32'b0;
                half          <= 1'b0;
                ahb_write     <= axi_write;
                ahb_valid     <= 1'b1;

                if (axi_write) begin
                    ahb_wdata <= axi_wdata[15:0];
                    ahb_wstrb <= axi_wstrb[1:0];
                end else begin
                    ahb_wdata <= 16'b0;
                    ahb_wstrb <= 2'b0;
                end
            end

            if (ahb_valid && ahb_ready) begin
                if (!ahb_write)
                    read_buffer[half*16 +: 16] <= ahb_rdata;

                if (!half) begin
                    half <= 1'b1;

                    if (ahb_write) begin
                        ahb_wdata <= write_buffer[31:16];
                        ahb_wstrb <= strobe_buffer[3:2];
                    end
                end else begin
                    ahb_valid <= 1'b0;
                    done <= 1'b1;

                    if (!ahb_write)
                        axi_rdata_out <= {ahb_rdata, read_buffer[15:0]};
                end
            end
        end
    end

endmodule