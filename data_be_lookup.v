`timescale 1ns / 1ps

//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 02/02/2026 03:07:10 PM
// Design Name: 
// Module Name: system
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


module data_be_generator (
    input  [1:0] n,              // address offset (addr[1:0]) 
    input  [6:0] opcode,         // opcode 
    input  [2:0] funct3,         // funct3 
    output reg [3:0] data_be_1,  // first access byte enable
    output reg [3:0] data_be_2,  // second access byte enable
    output wire second_access     // if second access is needed, the flag is set high
);

    // Opcode definitions
    localparam LOAD  = 7'b0000011;
    localparam STORE = 7'b0100011;
    
    // funct3 definitions
    localparam F3_B  = 3'b000;  // LB, SB
    localparam F3_H  = 3'b001;  // LH, SH
    localparam F3_W  = 3'b010;  // LW, SW
    localparam F3_BU = 3'b100;  // LBU
    localparam F3_HU = 3'b101;  // LHU

    // Second access is needed if data_be_2 is non-zero
    assign second_access = |data_be_2;

    always @(*) begin
        // Default values
        data_be_1 = 4'b0000;
        data_be_2 = 4'b0000;
        
        if (opcode == LOAD || opcode == STORE) begin
            case (funct3)
                // Word: LW, SW
                F3_W: begin
                    case (n)
                        2'b00: begin data_be_1 = 4'b1111; data_be_2 = 4'b0000; end
                        2'b01: begin data_be_1 = 4'b1110; data_be_2 = 4'b0001; end
                        2'b10: begin data_be_1 = 4'b1100; data_be_2 = 4'b0011; end
                        2'b11: begin data_be_1 = 4'b1000; data_be_2 = 4'b0111; end
                    endcase
                end
                
                // Halfword: LH, SH, LHU
                F3_H, F3_HU: begin
                    case (n)
                        2'b00: begin data_be_1 = 4'b0011; data_be_2 = 4'b0000; end
                        2'b01: begin data_be_1 = 4'b0110; data_be_2 = 4'b0000; end
                        2'b10: begin data_be_1 = 4'b1100; data_be_2 = 4'b0000; end
                        2'b11: begin data_be_1 = 4'b1000; data_be_2 = 4'b0001; end // Border case for Loading Halfword
                    endcase
                end
                
                // Byte: LB, SB, LBU
                F3_B, F3_BU: begin
                    case (n)
                        2'b00: data_be_1 = 4'b0001;
                        2'b01: data_be_1 = 4'b0010;
                        2'b10: data_be_1 = 4'b0100;
                        2'b11: data_be_1 = 4'b1000;
                    endcase
                    data_be_2 = 4'b0000;  // bytes never need 2nd access
                end
                
                default: begin
                    data_be_1 = 4'b1111;
                    data_be_2 = 4'b1111;
                end
            endcase
        end
    end

endmodule
