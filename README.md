\##UART Communication — FPGA

A UART transmitter and receiver implemented in Verilog for Artix-7 FPGA (Basys3 board), developed in Vivado 2022.2.



\##What it does

The design receives a byte from a PC over serial communication and sends it back. This is called an echo test and it confirms that both the transmitter and receiver are working correctly. An LED blinks each time a byte is received.



\##Baud rates

The project supports both 9600 and 115200 baud. A switch on the board selects between them.



\##Protocol

The design uses the 8N1 format, which means 8 data bits, no parity bit, and 1 stop bit. Data is sent starting from the least significant bit.



\##Files

The src folder contains the transmitter, receiver, and top-level modules. The sim folder contains the testbench. The constraints folder contains the pin assignments for the Basys3 board.



\##How to run

Open Vivado 2022.2 and run the create\_project.tcl script from the TCL console. This will set up the project automatically. Then run synthesis, implementation, and generate the bitstream. For simulation, set the top module to uart\_tb and run all.



\##Testing from PC

Connect the Basys3 board via USB and open any serial terminal such as PuTTY or the Python script included in the project. Type any character and the board will echo it back.



\##Author

Nishonov Ilhomjon

