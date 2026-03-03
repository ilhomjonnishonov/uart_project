// ============================================================
// uart_tx.v - UART Transmitter
// Format  : 8N1 (8 data bits, No parity, 1 stop bit)
// Fix     : Merged baud_cnt into single always block
//           to eliminate Multiple Driver (MDRV-1) DRC error
// ============================================================
`timescale 1ns / 1ps

(* DONT_TOUCH = "yes" *)
module uart_tx #(
    parameter CLK_FREQ  = 100_000_000,
    parameter BAUD_RATE = 115200
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire [7:0] data_in,
    input  wire       tx_start,
    output reg        tx,
    output reg        tx_busy,
    output reg        tx_done
);

// ---- Baud divider constant ----
localparam integer BAUD_DIV = CLK_FREQ / BAUD_RATE;

// ---- State encoding ----
localparam [1:0] IDLE  = 2'd0,
                 START = 2'd1,
                 DATA  = 2'd2,
                 STOP  = 2'd3;

// ---- Registers ----
(* DONT_TOUCH = "yes" *) reg [1:0]                    state;
(* DONT_TOUCH = "yes" *) reg [$clog2(BAUD_DIV)-1:0]  baud_cnt;
(* DONT_TOUCH = "yes" *) reg [7:0]                    shift_reg;
(* DONT_TOUCH = "yes" *) reg [2:0]                    bit_idx;

// ---- Single always block (no multiple drivers) ----
always @(posedge clk) begin
    if (!rst_n) begin
        state     <= IDLE;
        baud_cnt  <= 0;
        shift_reg <= 8'h00;
        bit_idx   <= 3'd0;
        tx        <= 1'b1;
        tx_busy   <= 1'b0;
        tx_done   <= 1'b0;
    end else begin
        tx_done <= 1'b0; // default: pulse only 1 cycle

        case (state)
            // --------------------------------------------------
            IDLE: begin
                tx       <= 1'b1;   // idle line HIGH
                tx_busy  <= 1'b0;
                baud_cnt <= 0;
                if (tx_start) begin
                    shift_reg <= data_in;
                    tx_busy   <= 1'b1;
                    state     <= START;
                end
            end

            // --------------------------------------------------
            START: begin
                tx <= 1'b0;         // start bit = LOW
                if (baud_cnt == BAUD_DIV - 1) begin
                    baud_cnt <= 0;
                    bit_idx  <= 3'd0;
                    state    <= DATA;
                end else begin
                    baud_cnt <= baud_cnt + 1;
                end
            end

            // --------------------------------------------------
            DATA: begin
                tx <= shift_reg[0]; // LSB first
                if (baud_cnt == BAUD_DIV - 1) begin
                    baud_cnt  <= 0;
                    shift_reg <= {1'b0, shift_reg[7:1]}; // right shift
                    if (bit_idx == 3'd7) begin
                        state <= STOP;
                    end else begin
                        bit_idx <= bit_idx + 1;
                    end
                end else begin
                    baud_cnt <= baud_cnt + 1;
                end
            end

            // --------------------------------------------------
            STOP: begin
                tx <= 1'b1;         // stop bit = HIGH
                if (baud_cnt == BAUD_DIV - 1) begin
                    baud_cnt <= 0;
                    tx_busy  <= 1'b0;
                    tx_done  <= 1'b1;
                    state    <= IDLE;
                end else begin
                    baud_cnt <= baud_cnt + 1;
                end
            end

            // --------------------------------------------------
            default: begin
                state    <= IDLE;
                tx       <= 1'b1;
                tx_busy  <= 1'b0;
                baud_cnt <= 0;
            end
        endcase
    end
end

endmodule