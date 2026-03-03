// ============================================================
// uart_top.v - Top-Level: Echo + LED indicator
// Behaviour:
//   ? Receives a byte from PC via RX
//   ? Echoes it back via TX  (loopback / echo test)
//   ? LED[0] blinks on each received byte
//   ? SW[0] = 0 ¡æ 9600 baud | SW[0] = 1 ¡æ 115200 baud
// Board: Basys3 (Artix-7) - change pins in .xdc for others
// Fix: Added DONT_TOUCH + keep_hierarchy to prevent opt_design
//      from removing logic incorrectly flagged as "empty"
// ============================================================
`timescale 1ns / 1ps

(* DONT_TOUCH = "yes" *)
module uart_top #(
    parameter CLK_FREQ = 100_000_000
)(
    input  wire       clk,       // 100 MHz on-board clock
    input  wire       rst_btn,   // BTNC - active HIGH reset
    input  wire       rx,        // USB-UART RX pin
    input  wire       sw0,       // SW0: baud select (0=9600, 1=115200)
    output wire       tx,        // USB-UART TX pin
    output wire [3:0] led        // LED indicators
);

// ---- Synchronous reset (avoids async reset optimization issue) ----
reg rst_sync1, rst_sync2;
always @(posedge clk) begin
    rst_sync1 <= rst_btn;
    rst_sync2 <= rst_sync1;
end
wire rst_n = ~rst_sync2;

// ---- SW0 input synchronizer ----
reg sw0_sync1, sw0_sync2;
always @(posedge clk) begin
    sw0_sync1 <= sw0;
    sw0_sync2 <= sw0_sync1;
end
wire sw0_s = sw0_sync2;

// ---- Internal wires ----
wire       tx_9600,      tx_115200;
wire       tx_busy_9600, tx_busy_115200;
wire       tx_done_9600, tx_done_115200;
wire [7:0] rx_data_9600, rx_data_115200;
wire       rx_done_9600, rx_done_115200;
wire       rx_busy_9600, rx_busy_115200;

// ---- Echo buffer ----
(* DONT_TOUCH = "yes" *) reg [7:0] echo_buf;
(* DONT_TOUCH = "yes" *) reg       tx_start_r;

wire rx_done_sel       = sw0_s ? rx_done_115200  : rx_done_9600;
wire [7:0] rx_data_sel = sw0_s ? rx_data_115200  : rx_data_9600;

always @(posedge clk) begin
    if (!rst_n) begin
        echo_buf   <= 8'h00;
        tx_start_r <= 1'b0;
    end else begin
        tx_start_r <= 1'b0;
        if (rx_done_sel) begin
            echo_buf   <= rx_data_sel;
            tx_start_r <= 1'b1;
        end
    end
end

// ---- 9600 baud TX ----
(* DONT_TOUCH = "yes" *)
uart_tx #(.CLK_FREQ(CLK_FREQ), .BAUD_RATE(9600)) u_tx_9600 (
    .clk      (clk),
    .rst_n    (rst_n),
    .data_in  (echo_buf),
    .tx_start (sw0_s ? 1'b0 : tx_start_r),
    .tx       (tx_9600),
    .tx_busy  (tx_busy_9600),
    .tx_done  (tx_done_9600)
);

// ---- 9600 baud RX ----
(* DONT_TOUCH = "yes" *)
uart_rx #(.CLK_FREQ(CLK_FREQ), .BAUD_RATE(9600)) u_rx_9600 (
    .clk      (clk),
    .rst_n    (rst_n),
    .rx       (rx),
    .data_out (rx_data_9600),
    .rx_done  (rx_done_9600),
    .rx_busy  (rx_busy_9600)
);

// ---- 115200 baud TX ----
(* DONT_TOUCH = "yes" *)
uart_tx #(.CLK_FREQ(CLK_FREQ), .BAUD_RATE(115200)) u_tx_115200 (
    .clk      (clk),
    .rst_n    (rst_n),
    .data_in  (echo_buf),
    .tx_start (sw0_s ? tx_start_r : 1'b0),
    .tx       (tx_115200),
    .tx_busy  (tx_busy_115200),
    .tx_done  (tx_done_115200)
);

// ---- 115200 baud RX ----
(* DONT_TOUCH = "yes" *)
uart_rx #(.CLK_FREQ(CLK_FREQ), .BAUD_RATE(115200)) u_rx_115200 (
    .clk      (clk),
    .rst_n    (rst_n),
    .rx       (rx),
    .data_out (rx_data_115200),
    .rx_done  (rx_done_115200),
    .rx_busy  (rx_busy_115200)
);

// ---- TX output MUX ----
assign tx = sw0_s ? tx_115200 : tx_9600;

// ---- LED[0]: blink ~50ms on each received byte ----
(* DONT_TOUCH = "yes" *) reg [23:0] led_cnt;
(* DONT_TOUCH = "yes" *) reg        led_flag;

always @(posedge clk) begin
    if (!rst_n) begin
        led_cnt  <= 24'd0;
        led_flag <= 1'b0;
    end else begin
        if (rx_done_sel) begin
            led_flag <= 1'b1;
            led_cnt  <= 24'd0;
        end else if (led_flag) begin
            if (led_cnt == 24'd4_999_999)
                led_flag <= 1'b0;
            else
                led_cnt <= led_cnt + 1'b1;
        end
    end
end

// ---- LED assignments ----
assign led[0] = led_flag;                              // RX activity blink
assign led[1] = sw0_s ? tx_busy_115200 : tx_busy_9600; // TX busy
assign led[2] = sw0_s;                                 // Baud: 0=9600, 1=115200
assign led[3] = sw0_s ? rx_busy_115200 : rx_busy_9600; // RX busy

endmodule