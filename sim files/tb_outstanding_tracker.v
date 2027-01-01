`timescale 1ns / 1ps

module tb_outstanding_tracker;

reg clk = 0;
reg reset = 1;
reg req_accept = 0;
reg [1:0] req_master_id = 0;
reg resp_done = 0;
wire [1:0] resp_master_id;
wire full;
wire empty;

always #5 clk = ~clk;

outstanding_tracker #(
    .ID_WIDTH(2),
    .DEPTH(4)
) dut (
    .clk(clk),
    .reset(reset),
    .req_accept(req_accept),
    .req_master_id(req_master_id),
    .resp_done(resp_done),
    .resp_master_id(resp_master_id),
    .full(full),
    .empty(empty)
);

task push_id;
    input [1:0] id;
    begin
        @(negedge clk);
        req_master_id = id;
        req_accept = 1;
        @(negedge clk);
        req_accept = 0;
    end
endtask

task pop_check;
    input [1:0] expected_id;
    begin
        if (empty)
            $fatal(1, "Tracker unexpectedly empty");
        if (resp_master_id !== expected_id)
            $fatal(1, "Expected ID %0d, got %0d",
                   expected_id, resp_master_id);
        @(negedge clk);
        resp_done = 1;
        @(negedge clk);
        resp_done = 0;
    end
endtask

initial begin
    $display("Starting outstanding tracker test");

    repeat (2) @(posedge clk);
    reset = 0;

    if (!empty)
        $fatal(1, "Tracker should be empty after reset");

    push_id(2'd1);
    push_id(2'd2);
    push_id(2'd3);

    if (empty)
        $fatal(1, "Tracker should not be empty");
    if (full)
        $fatal(1, "Tracker should not be full");

    pop_check(2'd1);
    pop_check(2'd2);
    pop_check(2'd3);

    if (!empty)
        $fatal(1, "Tracker should be empty after all responses");

    push_id(2'd0);
    push_id(2'd1);
    push_id(2'd2);
    push_id(2'd3);

    if (!full)
        $fatal(1, "Tracker should be full after four requests");

    pop_check(2'd0);
    pop_check(2'd1);
    pop_check(2'd2);
    pop_check(2'd3);

    if (!empty)
        $fatal(1, "Tracker should be empty at end");

    $display("PASS: Outstanding tracker FIFO order, full and empty checks passed");
   
end

initial begin
    #2000;
    $fatal(1, "TIMEOUT: Outstanding tracker test did not complete");
end

endmodule
