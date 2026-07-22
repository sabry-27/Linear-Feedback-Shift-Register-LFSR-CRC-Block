module LFSR (
    input  wire       CLK, RST, ACTIVE, DATA,
    output reg        CRC, Valid
);

    reg  [7:0] LFSR;                     // 8-bit register: LFSR[7]=R7 ... LFSR[0]=R0
    reg        ACTIVE_d;                 // delayed ACTIVE, used to detect falling edge
    reg        shifting_out;             // 1 while CRC bits are being shifted out
    reg  [3:0] bit_cnt;                  // counts CRC bits already sent (0..7)

    integer N;
    parameter [7:0] Taps = 8'b01000100;  // tap positions: bit6 and bit2 (per diagram)

    wire Feedback = LFSR[0] ^ DATA;

    always @(posedge CLK or negedge RST) begin
        if (!RST) begin
            LFSR         <= 8'hD8;
            CRC          <= 1'b0;
            Valid        <= 1'b0;
            ACTIVE_d     <= 1'b0;
            shifting_out <= 1'b0;
            bit_cnt      <= 4'd0;
        end
        else begin
            ACTIVE_d <= ACTIVE;

            if (ACTIVE) begin
                // ---- shift a data bit into the LFSR ----
                LFSR[7] <= Feedback;
                for (N = 0; N <= 6; N = N + 1)
                    if (Taps[N])
                        LFSR[N] <= LFSR[N+1] ^ Feedback;
                    else
                        LFSR[N] <= LFSR[N+1];

                CRC          <= 1'b0;
                Valid        <= 1'b0;
                shifting_out <= 1'b0;
                bit_cnt      <= 4'd0;
            end
            else if (ACTIVE_d && !ACTIVE) begin
                // ---- ACTIVE just deasserted: LFSR now holds the CRC.
                //      Output R7 (MSB) first, start 8-cycle shift-out. ----
                CRC          <= LFSR[7];
                LFSR         <= {LFSR[6:0], 1'b0};
                Valid        <= 1'b1;
                shifting_out <= 1'b1;
                bit_cnt      <= 4'd1;
            end
            else if (shifting_out) begin
                // ---- keep shifting remaining CRC bits out ----
                CRC     <= LFSR[7];
                LFSR    <= {LFSR[6:0], 1'b0};
                Valid   <= 1'b1;
                bit_cnt <= bit_cnt + 1'b1;

                if (bit_cnt == 4'd7)
                    shifting_out <= 1'b0;   // this cycle sends the 8th (last, R0) bit
            end
            else begin
                // ---- idle: no data, no pending CRC output ----
                CRC   <= 1'b0;
                Valid <= 1'b0;
            end
        end
    end

endmodule