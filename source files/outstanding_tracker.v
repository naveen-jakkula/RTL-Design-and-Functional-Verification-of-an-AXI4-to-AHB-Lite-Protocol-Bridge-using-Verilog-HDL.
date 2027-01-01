module outstanding_tracker #(
    parameter ID_WIDTH = 1,
    parameter DEPTH    = 4,
    parameter PTR_WIDTH = $clog2(DEPTH),
    parameter COUNT_WIDTH = $clog2(DEPTH + 1)
)(
    input  wire                  clk,
    input  wire                  reset,

    input  wire                  req_accept,
    input  wire [ID_WIDTH-1:0]   req_master_id,

    input  wire                  resp_done,
    output wire [ID_WIDTH-1:0]   resp_master_id,

    output wire                  full,
    output wire                  empty
);

    reg [ID_WIDTH-1:0] id_fifo [0:DEPTH-1];
    reg [PTR_WIDTH-1:0] wr_ptr;
    reg [PTR_WIDTH-1:0] rd_ptr;
    reg [COUNT_WIDTH-1:0] count;

    assign full  = (count == DEPTH);
    assign empty = (count == 0);

    assign resp_master_id = id_fifo[rd_ptr];

    wire push = req_accept && (!full || resp_done);
    wire pop  = resp_done && !empty;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            wr_ptr <= 0;
            rd_ptr <= 0;
            count  <= 0;
        end else begin
            if (push) begin
                id_fifo[wr_ptr] <= req_master_id;

                if (wr_ptr == DEPTH-1)
                    wr_ptr <= 0;
                else
                    wr_ptr <= wr_ptr + 1'b1;
            end

            if (pop) begin
                if (rd_ptr == DEPTH-1)
                    rd_ptr <= 0;
                else
                    rd_ptr <= rd_ptr + 1'b1;
            end

            case ({push, pop})
                2'b10: count <= count + 1'b1;
                2'b01: count <= count - 1'b1;
                default: count <= count;
            endcase
        end
    end

endmodule