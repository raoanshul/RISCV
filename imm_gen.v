

`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/09/2025 11:17:27 AM
// Design Name: 
// Module Name: imm_gen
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


module imm_gen (
    input  [31:0] instr_read,
    output reg [31:0] Q
);
    wire [6:0] opcode = instr_read[6:0];

    always @* begin
        case (opcode)
            7'b0110111,   // LUI
            7'b0010111:  // AUIPC
                Q = { instr_read[31:12],12'b0};
            7'b0100011:// STORE
                Q = {{20{instr_read[31]}},instr_read[31:25],instr_read[11:7]};
            7'b0000011: // LOAD
                Q = { {20{instr_read[31]}}, instr_read[31:20] };                      
            7'b1100011: //BRANCH
                Q = {{20{instr_read[31]}},instr_read[31],instr_read[7],instr_read[30:25],instr_read[11:8],1'b0} ;
            7'b1100111: //JALR
                Q = { {20{instr_read[31]}}, instr_read[31:20] };
            7'b1101111: // JAL
                Q = {{20{instr_read[31]}},instr_read[19:12],instr_read[20],instr_read[30:21],1'b0} ;
            7'b1110011: // CSRRS
                Q = { {20{instr_read[31]}}, instr_read[31:20] };
            default: 
                Q = { {20{instr_read[31]}}, instr_read[31:20] };
        endcase
    end

endmodule