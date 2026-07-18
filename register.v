`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/28/2025 11:17:41 AM
// Design Name: 
// Module Name: register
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


module register_set(
    input [31:0] D,
    input [4:0] A_D,
    input [4:0] A_Q0,
    input [4:0] A_Q1,
    input write_enable,
    input res,
    input clk,
    output reg [31:0] Q0,
    output reg [31:0] Q1
);
    integer i;
    reg[31:0]x[31:0] ; // definition for the 32 registers from x0 to x31

    // Asynchronous reads 
    always @(*)
    begin

        Q0 = (A_Q0 == 5'd0)? 32'd0 : x[A_Q0];
        Q1 = (A_Q1 == 5'd0)? 32'd0 : x[A_Q1];

    end
    // Synchronous Write at positive edge of clock  
    always @(posedge clk)
    begin
        if (res)
            begin
                for (i = 0; i < 32; i = i + 1)
                    x[i] <= 32'd0;
            end
        else if(write_enable && A_D!=5'd0)
        begin
            x[A_D] <= D ;
        end
    end

endmodule
