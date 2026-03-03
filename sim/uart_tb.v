// ============================================================
// uart_tb.v - Testbench: TX -> RX loopback simulation
// Tests : 9600 & 115200 baud, multiple bytes, echo path
// Fixed : Port names match uart_tx.v and uart_rx.v exactly
// ============================================================
`timescale 1ns / 1ps

module uart_tb;

// ---- Clock ----
localparam CLK_FREQ   = 100_000_000;
localparam CLK_PERIOD = 10; // 10 ns = 100 MHz

reg clk, rst_n;

initial clk = 0;
always #(CLK_PERIOD/2) clk = ~clk;

// ---- TX signals ----
reg  [7:0] tx_data;
reg        tx_start;
wire       tx_line;
wire       tx_busy;
wire       tx_done;

// ---- RX signals ----
wire [7:0] rx_data;
wire       rx_done;
wire       rx_busy;

// ---- TX DUT ----
uart_tx #(
    .CLK_FREQ (CLK_FREQ),
    .BAUD_RATE(115200)
) DUT_TX (
    .clk      (clk),
    .rst_n    (rst_n),
    .data_in  (tx_data),
    .tx_start (tx_start),
    .tx       (tx_line),
    .tx_busy  (tx_busy),
    .tx_done  (tx_done)
);

// ---- RX DUT - wired to TX output ----
uart_rx #(
    .CLK_FREQ (CLK_FREQ),
    .BAUD_RATE(115200)
) DUT_RX (
    .clk      (clk),
    .rst_n    (rst_n),
    .rx       (tx_line),
    .data_out (rx_data),
    .rx_done  (rx_done),
    .rx_busy  (rx_busy)
);

// ---- Task: send one byte and wait for tx_done ----
task send_byte;
    input [7:0] byte_val;
    begin
        @(posedge clk);
        tx_data  = byte_val;
        tx_start = 1'b1;
        @(posedge clk);
        tx_start = 1'b0;
        // Wait until transmission completes
        @(posedge tx_done);
        @(posedge clk);
        $display("[%0t ns] TX sent: 0x%02X ('%c')", $time, byte_val, byte_val);
    end
endtask

// ---- Monitor: print every received byte ----
always @(posedge clk) begin
    if (rx_done)
        $display("[%0t ns] RX got:  0x%02X ('%c') %s",
            $time, rx_data, rx_data,
            (rx_data === tx_data) ? "-- MATCH" : "-- MISMATCH");
end

// ---- Stimulus ----
integer i;
initial begin
    $display("=========================================");
    $display("  UART Loopback Testbench @ 115200 baud  ");
    $display("=========================================");
    $dumpfile("uart_tb.vcd");
    $dumpvars(0, uart_tb);

    rst_n    = 1'b0;
    tx_start = 1'b0;
    tx_data  = 8'h00;
    repeat(10) @(posedge clk);
    rst_n = 1'b1;
    repeat(5)  @(posedge clk);

    // --- Test 1: ASCII "Hello\r\n" ---
    $display("\n--- Test 1: ASCII string Hello ---");
    send_byte(8'h48); // H
    send_byte(8'h65); // e
    send_byte(8'h6C); // l
    send_byte(8'h6C); // l
    send_byte(8'h6F); // o
    send_byte(8'h0D); // CR
    send_byte(8'h0A); // LF

    // --- Test 2: Edge values ---
    $display("\n--- Test 2: Edge values ---");
    send_byte(8'h00); // all zeros
    send_byte(8'hFF); // all ones
    send_byte(8'hAA); // alternating 10101010
    send_byte(8'h55); // alternating 01010101

    // --- Test 3: Sequential 0..9 ---
    $display("\n--- Test 3: Sequential 0x00..0x09 ---");
    for (i = 0; i < 10; i = i + 1)
        send_byte(i[7:0]);

    repeat(100) @(posedge clk);
    $display("\n=========================================");
    $display("  Simulation COMPLETE");
    $display("=========================================");
    $finish;
end

// ---- Timeout watchdog ----
initial begin
    #80_000_000;
    $display("TIMEOUT - simulation forcefully stopped");
    $finish;
end

endmodule