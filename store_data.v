`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 02/02/2026 03:07:10 PM
// Design Name: 
// Module Name: store_data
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

module store_data (
    input  [1:0]  n, // address offset
    input  [2:0]  funct3, // operation type
    input  [31:0] W, // rs2_val
    output reg [31:0] data_out // rotated data for memory
);

    always @(*) begin
        case (funct3)
            // SW (funct3 = 010) - rotate word by n bytes
            3'b010: begin
                case (n)
                    2'b00: data_out = W; // No rotation when there is no address offset
                    2'b01: data_out = {W[23:0], W[31:24]}; // Rotate left 1 byte 
                    2'b10: data_out = {W[15:0], W[31:16]}; // Rotate left 2 bytes
                    2'b11: data_out = {W[7:0], W[31:8]}; // Rotate left 3 bytes
                endcase
            end

            // SH (funct3 = 001) - rotate halfword by n bytes
            3'b001: begin
                case (n)
                    2'b00: data_out = {16'b0, W[15:0]}; // Bytes at position 0 and 1
                    2'b01: data_out = {8'b0, W[15:0], 8'b0}; // Bytes at postion 1 and 2
                    2'b10: data_out = {W[15:0], 16'b0}; // Bytes at position 2,and 3
                    2'b11: data_out = {W[7:0], 16'b0, W[15:8]}; // Byte at position 3 in word1 & Byte at positoin 0 in word2
                endcase
            end

            // SB (funct3 = 000) - shift byte 
            3'b000: begin
                case (n)
                    2'b00: data_out = {24'b0, W[7:0]};
                    2'b01: data_out = {16'b0, W[7:0], 8'b0};
                    2'b10: data_out = {8'b0, W[7:0], 16'b0};
                    2'b11: data_out = {W[7:0], 24'b0};
                endcase
            end

            default: data_out = W;
        endcase
    end

endmodule