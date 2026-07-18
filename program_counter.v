`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/29/2025 12:50:05 PM
// Design Name: 
// Module Name: program_counter
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module program_counter(
    input [31:0] D, // Jump Addr
    input MODE, // when MODE = 1, load a jump address, otherwise increment by 4
    input ENABLE, // Enable signal. Only with ENABLE = '1', jump addresses can be loaded or the program counter can be incremented.
    input RES, // . With RES = '1', the program counter is initialized with the boot ROM address (0x1A00_0000)
    input CLK,
    output reg [31:0] PC_OUT
);

    // Constant boot address
    localparam BOOT_ADDR = 32'h1A00_0000;

    always @(posedge CLK)
    begin
        if(RES)
            begin
                PC_OUT <= BOOT_ADDR;
            end
        else if(ENABLE)
        begin
            if (MODE)
                begin
                    PC_OUT <= D;
                end
            else
                begin
                    PC_OUT <= PC_OUT + 32'd4;
                end
        end
    end

endmodule