`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/22/2025 02:11:29 PM
// Design Name: 
// Module Name: alu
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

`define ALU_BSP_A 6'b111100
`define ALU_BSP_B 6'b111101
`define ALU_ADD_OP 6'b000000
`define ALU_SUB_OP 6'b000001
`define ALU_AND_OP 6'b000010
`define ALU_OR_OP 6'b000011
`define ALU_XOR_OP 6'b000100
`define ALU_SLL_OP 6'b000101
`define ALU_SRA_OP 6'b000110
`define ALU_SRL_OP 6'b000111
`define ALU_SLT_OP 6'b001000
`define ALU_SLTU_OP 6'b001001
`define ALU_MUL_OP 6'b001010
`define ALU_BEQ_OP 6'b010000
`define ALU_BNE_OP 6'b010001
`define ALU_BLT_OP 6'b010010
`define ALU_BGE_OP 6'b010011
`define ALU_BLTU_OP 6'b010100
`define ALU_BGEU_OP 6'b010101
`define ALU_LUI_OP  6'b010110
`define ALU_AUIPC_OP 6'b011110
`define ALU_JAL_OP 6'b011100
`define ALU_JALR_OP 6'b011101
`define ALU_INTERRUPT_ADDR_OP 6'b001101
`define ALU_MRET_OP 6'b001110
`define ALU_SRAI_OP 6'b011111
`define ALU_CSRRS   6'b100000


module alu(
    input [5:0] S,
    input [31:0] A,
    input [31:0] B,
    output reg CMP,
    output reg [31:0] Q
);
    always@(S,A,B)
    begin
        Q = 32'd0 ;
        CMP = 0;
        case(S)
            `ALU_BSP_A:Q=A;
            `ALU_BSP_B:Q=B;
            `ALU_ADD_OP:Q= $signed(A)+$signed(B);
            `ALU_SUB_OP: Q = $signed(A)-$signed(B);
            `ALU_AND_OP: Q = A & B;
            `ALU_OR_OP: Q = A | B;
            `ALU_XOR_OP: Q = A ^ B;
            `ALU_SLL_OP: Q = A << B; // changed from B[4:0]
            `ALU_SRA_OP: Q =  $signed(A) >>> B; // changed from B[4:0]
            `ALU_SRAI_OP: Q =  $signed(A) >>> B[4:0]; 
            `ALU_SRL_OP: Q = A >> B;// changed from B[4:0]
            `ALU_SLT_OP: Q = ($signed(A)<$signed(B)) ? 32'h00000001 : 32'h00000000;
            `ALU_SLTU_OP: Q = (A < B) ? 32'h00000001 : 32'h00000000;
            `ALU_MUL_OP: Q = $signed(A) * $signed(B);
            `ALU_BEQ_OP : CMP = $signed(A)== $signed(B) ? 1'b1 : 1'b0;
            `ALU_BNE_OP : CMP = $signed(A)!= $signed(B) ? 1'b1 : 1'b0;
            `ALU_BLT_OP:  CMP = $signed(A) < $signed(B) ? 1'b1 : 1'b0;
            `ALU_BGE_OP : CMP = $signed(A) >= $signed(B) ? 1'b1 : 1'b0;
            `ALU_BLTU_OP :CMP = A < B ? 1'b1 : 1'b0;
            `ALU_BGEU_OP: CMP = A >= B ? 1'b1 : 1'b0;
            `ALU_LUI_OP: Q = B;
            `ALU_AUIPC_OP: Q = A + B;
            `ALU_JAL_OP: begin Q = A + 4; CMP = 1; end// PC + 4
            `ALU_JALR_OP: begin Q = A + 4; CMP = 1;end// PC + 4
            `ALU_INTERRUPT_ADDR_OP: begin Q = ({27'b0, A} << 2) + 32'h1C008000;CMP = 1;end
            `ALU_MRET_OP: begin Q = A; CMP = 1;end
            `ALU_CSRRS: begin Q = B; end 
            default : begin Q=32'h0;   CMP = 0; end
        endcase

    end
endmodule
