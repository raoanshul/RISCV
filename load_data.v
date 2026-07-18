`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 02/02/2026 03:07:56 PM
// Design Name: 
// Module Name: load_data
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

module load_data (
    input  [1:0]  n,           // address offset
    input  [2:0]  funct3,      // operation type
    input  [31:0] A,           // data from first memory access
    input  [31:0] B,           // data from second memory access 
    output reg [31:0] data_out // final data for register
);

    always @(*) begin
        case (funct3)
            // LW (funct3 = 010)
            3'b010: begin
                case (n)
                    2'b00: data_out = A;
                    2'b01: data_out = {B[7:0], A[31:8]};
                    2'b10: data_out = {B[15:0], A[31:16]};
                    2'b11: data_out = {B[23:0], A[31:24]};
                endcase
            end
            
            // LH (funct3 = 001) - signed halfword
            3'b001: begin
                case (n)
                    2'b00: data_out = {{16{A[15]}}, A[15:0]};
                    2'b01: data_out = {{16{A[23]}}, A[23:8]};
                    2'b10: data_out = {{16{A[31]}}, A[31:16]};
                    2'b11: data_out = {{16{B[7]}}, B[7:0], A[31:24]};
                endcase
            end
            
            // LHU (funct3 = 101) - unsigned halfword
            3'b101: begin
                case (n)
                    2'b00: data_out = {16'b0, A[15:0]};
                    2'b01: data_out = {16'b0, A[23:8]};
                    2'b10: data_out = {16'b0, A[31:16]};
                    2'b11: data_out = {16'b0, B[7:0], A[31:24]};
                endcase
            end
            
            // LB (funct3 = 000) - signed byte
            3'b000: begin
                case (n)
                    2'b00: data_out = {{24{A[7]}}, A[7:0]};
                    2'b01: data_out = {{24{A[15]}}, A[15:8]};
                    2'b10: data_out = {{24{A[23]}}, A[23:16]};
                    2'b11: data_out = {{24{A[31]}}, A[31:24]};
                endcase
            end
            
            // LBU (funct3 = 100) - unsigned byte
            3'b100: begin
                case (n)
                    2'b00: data_out = {24'b0, A[7:0]};
                    2'b01: data_out = {24'b0, A[15:8]};
                    2'b10: data_out = {24'b0, A[23:16]};
                    2'b11: data_out = {24'b0, A[31:24]};
                endcase
            end
            
            default: data_out = A;
        endcase
    end

endmodule
