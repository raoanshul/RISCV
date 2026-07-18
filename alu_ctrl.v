`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/10/2025 03:15:39 PM
// Design Name: 
// Module Name: alu_ctrl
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


`timescale 1ns/1ps

`define ALU_BSP_A   6'b111100
`define ALU_BSP_B   6'b111101
`define ALU_ADD_OP  6'b000000
`define ALU_SUB_OP  6'b000001
`define ALU_AND_OP  6'b000010
`define ALU_OR_OP   6'b000011
`define ALU_XOR_OP  6'b000100
`define ALU_SLL_OP  6'b000101
`define ALU_SRA_OP  6'b000110
`define ALU_SRL_OP  6'b000111
`define ALU_SLT_OP  6'b001000
`define ALU_SLTU_OP 6'b001001
`define ALU_MUL_OP  6'b001010
`define ALU_BEQ_OP  6'b010000
`define ALU_BNE_OP  6'b010001
`define ALU_BLT_OP  6'b010010
`define ALU_BGE_OP  6'b010011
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

module alu_ctrl(
    input  wire [2:0] funct_3,
    input  wire [6:0] funct_7,
    input  wire [3:0] aluop,
    output reg  [5:0] alu_sel
);
    always @* begin
        // default
        alu_sel = `ALU_ADD_OP;

        case (aluop)
            4'b0000: begin
                // default add (loads, stores, etc.)
                alu_sel = `ALU_ADD_OP;
            end

            4'b0101: begin
                // LUI
                alu_sel = `ALU_LUI_OP;
            end
            4'b0110: begin
               //AUIPC
               alu_sel = `ALU_AUIPC_OP; 
            end 
            4'b0100: begin
                // BRANCH instructions: pick by funct3
                case (funct_3)
                    3'b000: alu_sel = `ALU_BEQ_OP;
                    3'b001: alu_sel = `ALU_BNE_OP;
                    3'b100: alu_sel = `ALU_BLT_OP;
                    3'b101: alu_sel = `ALU_BGE_OP;
                    3'b110: alu_sel = `ALU_BLTU_OP;
                    3'b111: alu_sel = `ALU_BGEU_OP;
                    default: alu_sel = `ALU_ADD_OP;
                endcase
            end

            4'b0001: begin
                // R-type: use funct3 and sometimes funct7[5]
                case (funct_3)
                    3'b000: begin
                        // ADD, SUB, or MUL
                        if (funct_7 == 7'b0000001)
                            alu_sel = `ALU_MUL_OP;   // MUL
                        else if (funct_7== 7'b0100000)
                            alu_sel = `ALU_SUB_OP;
                        else
                            alu_sel = `ALU_ADD_OP;
                    end
                    3'b111: alu_sel = `ALU_AND_OP;
                    3'b110: alu_sel = `ALU_OR_OP;
                    3'b100: alu_sel = `ALU_XOR_OP;
                    3'b001: alu_sel = `ALU_SLL_OP;
                    3'b101: begin
                        // SRL or SRA
                        if (funct_7== 7'b0100000)
                            alu_sel = `ALU_SRA_OP;
                        else
                            alu_sel = `ALU_SRL_OP;
                    end
                    3'b010: alu_sel = `ALU_SLT_OP;
                    3'b011: alu_sel = `ALU_SLTU_OP;
                    default: alu_sel = `ALU_ADD_OP;
                endcase
            end

            4'b0010: begin
                // I-type ALU (ADDI, ANDI, ORI, XORI, SLTI, SLTIU, SLLI, SRLI, SRAI)
                case (funct_3)
                    3'b000: alu_sel = `ALU_ADD_OP;    // ADDI
                    3'b111: alu_sel = `ALU_AND_OP;    // ANDI
                    3'b110: alu_sel = `ALU_OR_OP;     // ORI
                    3'b100: alu_sel = `ALU_XOR_OP;    // XORI
                    3'b010: alu_sel = `ALU_SLT_OP;    // SLTI
                    3'b011: alu_sel = `ALU_SLTU_OP;   // SLTIU
                    3'b001: alu_sel = `ALU_SLL_OP;    // SLLI (shamt in imm)
                    3'b101: begin
                        // SRLI / SRAI: funct7 bit 5 decides
                        if (funct_7[5])
                            alu_sel = `ALU_SRAI_OP;    // SRAI
                        else
                            alu_sel = `ALU_SRL_OP;    // SRLI
                    end
                    default: alu_sel = `ALU_ADD_OP;
                endcase
            end
            4'b0011: begin
                // JAL
                alu_sel = `ALU_JAL_OP;
            end
            4'b1000: begin
                // JALR
                alu_sel = `ALU_JALR_OP;
            end
            
            4'b1110: begin
                alu_sel = `ALU_INTERRUPT_ADDR_OP;                 
            end
            
            4'b1111: begin
                if (funct_3 == 3'b000) // MRET
                    alu_sel = `ALU_MRET_OP;      
                else     
                    alu_sel = `ALU_CSRRS;      
            end
            default: alu_sel = `ALU_ADD_OP; 
        endcase
    end
endmodule
