`timescale 1ns / 1ps

module tb_address_decoder;

reg [31:0] axi_addr;
wire HSEL0;
wire HSEL1;

address_decoder dut (
    .axi_addr(axi_addr),
    .HSEL0(HSEL0),
    .HSEL1(HSEL1)
);

task check_address;
    input [31:0] test_addr;
    input expected_hsel0;
    input expected_hsel1;
    begin
        axi_addr = test_addr;
        #1;
        if (HSEL0 !== expected_hsel0 || HSEL1 !== expected_hsel1) begin
            $display("FAIL: addr=%h HSEL0=%b HSEL1=%b",
                     axi_addr, HSEL0, HSEL1);
            $fatal(1, "Address decoder output mismatch");
        end
        else begin
            $display("PASS: addr=%h HSEL0=%b HSEL1=%b",
                     axi_addr, HSEL0, HSEL1);
        end
    end
endtask

initial begin
    $display("Starting address decoder test");

    check_address(32'h00000000, 1'b1, 1'b0);
    check_address(32'h00000010, 1'b1, 1'b0);
    check_address(32'h0000FFFF, 1'b1, 1'b0);

    check_address(32'h00010000, 1'b0, 1'b1);
    check_address(32'h00010010, 1'b0, 1'b1);
    check_address(32'h0001FFFF, 1'b0, 1'b1);

    check_address(32'h00020000, 1'b0, 1'b0);
    check_address(32'hFFFFFFFF, 1'b0, 1'b0);

    $display("PASS: Address decoder boundary tests completed");
    
end

endmodule
