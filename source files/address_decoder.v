module address_decoder (
    input  wire [31:0] axi_addr,

    output reg HSEL0,
    output reg HSEL1
);

always @(*) begin

    HSEL0 = 1'b0;
    HSEL1 = 1'b0;

    if (axi_addr <= 32'h0000FFFF) begin
        HSEL0 = 1'b1;
    end
    else if (axi_addr >= 32'h00010000 &&
             axi_addr <= 32'h0001FFFF) begin
        HSEL1 = 1'b1;
    end

end

endmodule