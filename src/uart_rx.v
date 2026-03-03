// ============================================================
// uart_rx.v - UART Receiver
// Format  : 8N1
// Fix     : Single always block - eliminates MDRV-1 DRC error
//           Mid-bit sampling for noise immunity
// ============================================================
`timescale 1ns / 1ps

(* DONT_TOUCH = "yes" *)
module uart_rx #(
    parameter CLK_FREQ  = 100_000_000,
    parameter BAUD_RATE = 115200
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       rx,
    output reg  [7:0] data_out,
    output reg        rx_done,
    output reg        rx_busy
);

// ---- Baud constants ----
localparam integer BAUD_DIV      = CLK_FREQ / BAUD_RATE;
localparam integer HALF_BAUD_DIV = BAUD_DIV / 2;

// ---- State encoding ----
localparam [1:0] IDLE  = 2'd0,
                 START = 2'd1,
                 DATA  = 2'd2,
                 STOP  = 2'd3;

// ---- 2-FF input synchronizer (metastability protection) ----
(* DONT_TOUCH = "yes" *) reg rx_ff1, rx_ff2;
always @(posedge clk) begin
    rx_ff1 <= rx;
    rx_ff2 <= rx_ff1;
end
wire rx_s = rx_ff2;

// ---- Registers ----
(* DONT_TOUCH = "yes" *) reg [1:0]                   state;
(* DONT_TOUCH = "yes" *) reg [$clog2(BAUD_DIV)-1:0] baud_cnt;
(* DONT_TOUCH = "yes" *) reg [7:0]                   shift_reg;
(* DONT_TOUCH = "yes" *) reg [2:0]                   bit_idx;

// ---- Single always block ----
always @(posedge clk) begin
    if (!rst_n) begin
        state     <= IDLE;
        baud_cnt  <= 0;
        shift_reg <= 8'h00;
        bit_idx   <= 3'd0;
        data_out  <= 8'h00;
        rx_done   <= 1'b0;
        rx_busy   <= 1'b0;
    end else begin
        rx_done <= 1'b0; // default pulse

        case (state)
            // --------------------------------------------------
            IDLE: begin
                rx_busy  <= 1'b0;
                baud_cnt <= 0;
                if (!rx_s) begin        // falling edge = start bit
                    rx_busy <= 1'b1;
                    state   <= START;
                end
            end

            // --------------------------------------------------
            START: begin
                // Wait to reach center of start bit
                if (baud_cnt == HALF_BAUD_DIV - 1) begin
                    baud_cnt <= 0;
                    if (!rx_s) begin    // still LOW - valid start bit
                        bit_idx <= 3'd0;
                        state   <= DATA;
                    end else begin      // glitch - back to idle
                        rx_busy <= 1'b0;
                        state   <= IDLE;
                    end
                end else begin
                    baud_cnt <= baud_cnt + 1;
                end
            end

            // --------------------------------------------------
            DATA: begin
                // Sample at center of each data bit
                if (baud_cnt == BAUD_DIV - 1) begin
                    baud_cnt  <= 0;
                    shift_reg <= {rx_s, shift_reg[7:1]}; // LSB first ¡æ shift right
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
                if (baud_cnt == BAUD_DIV - 1) begin
                    baud_cnt <= 0;
                    rx_busy  <= 1'b0;
                    if (rx_s) begin     // valid stop bit (HIGH)
                        data_out <= shift_reg;
                        rx_done  <= 1'b1;
                    end
                    state <= IDLE;
                end else begin
                    baud_cnt <= baud_cnt + 1;
                end
            end

            // --------------------------------------------------
            default: begin
                state   <= IDLE;
                rx_busy <= 1'b0;
            end
        endcase
    end
end

endmodule