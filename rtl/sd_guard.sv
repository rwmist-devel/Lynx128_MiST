// Between the disk controllers and user_io_sd: each of them asks as if it were alone, and the requests go one at a time.
//
//  - The image and the block of a request do not change until the ARM ends, and nobody else can ask meanwhile.
//  - If a controller takes its request back (a reset) or changes it, the ARM may have read it already: it ends here, and its
//    answer is not given to anybody. If it was a write it becomes a read.
//  - If the image changes, what a controller still had to write was for the one before: until that controller ends what it was
//    doing, its writes get their answer here and do not go to the card.
//
// A controller holds its request until ack rises, and then takes it away.
//
// Shaeon (Carlos Palmero) for rwmist-devel. GPL v3 or later.

module sd_guard #(
    parameter N = 2)
(
    input clk,

    input [N-1:0] mounted,
    input [N-1:0] working, // the controller has something half done
    input [N*32-1:0] lba,
    input [N-1:0] rd,
    input [N-1:0] wr,
    input [N*8-1:0] din,
    output [N-1:0] ack,
    output [N-1:0] serving,
    output strobe, // only of what has been read

    // user_io_sd
    output reg [31:0] sd_lba,
    output reg [N-1:0] sd_rd,
    output reg [N-1:0] sd_wr,
    output reg [7:0] sd_din,
    input sd_ack,
    input sd_strobe
);

    localparam [2:0] FREE = 3'd0, ASKED = 3'd1, MOVING = 3'd2, DROP = 3'd3, LAST = 3'd4;
    reg [2:0] state;
    reg [N-1:0] who;
    reg is_wr;
    reg orphan;
    reg dropped; // its request has gone: another one can come
    reg [N-1:0] stale;
    reg [3:0] hold [0:N-1];
    wire [N-1:0] ask = rd | wr;

    integer i;
    reg [N-1:0] first;
    reg [31:0] lba_first, lba_who;
    reg [7:0] din_who;
    always @(*) begin
        first = 0;
        lba_first = 32'd0;
        for (i = N - 1; i >= 0; i = i - 1)
            if (ask[i]) begin
                first = 0;
                first[i] = 1'b1;
                lba_first = lba[i*32 +: 32];
            end
        lba_who = 32'd0;
        din_who = 8'd0;
        for (i = 0; i < N; i = i + 1) begin
            lba_who = lba_who | (who[i] ? lba[i*32 +: 32] : 32'd0);
            din_who = din_who | (who[i] ? din[i*8 +: 8] : 8'd0);
        end
    end

    // it is still asking for the same
    wire same = is_wr ? |(wr & who) & ~|(rd & who) : |(rd & who);

    initial begin
        {state, who, is_wr, orphan, dropped, stale, sd_lba, sd_rd, sd_wr, sd_din} = 0;
        for (i = 0; i < N; i = i + 1)
            hold[i] = 4'd0;
    end

    always @(posedge clk) begin
        sd_din <= din_who;

        for (i = 0; i < N; i = i + 1)
            if (mounted[i]) begin
                stale[i] <= 1'b1;
                hold[i] <= 4'd15;
            end else if (hold[i] != 4'd0)
                hold[i] <= hold[i] - 4'd1;
            else if (~working[i] & ~ask[i] & ~serving[i])
                stale[i] <= 1'b0;

        case (state)
            FREE: begin
                who <= first;
                is_wr <= ~|(rd & first);
                orphan <= 1'b0;
                dropped <= 1'b0;
                sd_lba <= lba_first;
                if (|ask & ~sd_ack) begin
                    if (~|(rd & first) & |((stale | mounted) & first))
                        state <= DROP;
                    else begin
                        sd_rd <= rd & first;
                        sd_wr <= |(rd & first) ? {N{1'b0}} : first;
                        state <= ASKED;
                    end
                end
            end
            ASKED: begin
                if (~same | lba_who != sd_lba) begin
                    orphan <= 1'b1;
                    sd_rd <= who; // its data may not be there
                    sd_wr <= 0;
                end
                if (sd_ack) begin
                    sd_rd <= 0;
                    sd_wr <= 0;
                    state <= MOVING;
                end
            end
            MOVING: begin
                if (~|(ask & who))
                    dropped <= 1'b1;
                if (~sd_ack)
                    state <= orphan | dropped ? FREE : LAST;
            end
            // a write that is not for this disk: only its answer
            DROP:
                if (~|(ask & who))
                    state <= LAST;
            default:
                if (~|(ask & who))
                    state <= FREE;
        endcase
    end

    assign ack = (state == MOVING & sd_ack & ~orphan) | state == DROP ? who : {N{1'b0}};
    assign serving = state == FREE ? {N{1'b0}} : who;
    assign strobe = sd_strobe & state == MOVING & ~is_wr & ~orphan;

endmodule
