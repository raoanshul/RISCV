`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: csr
// Description: CSR (Control and Status Register) Module for RISC-V
//              Implements read-only CSRs: RDCYCLE, RDTIME, RDINSTRET, MHARTID
//////////////////////////////////////////////////////////////////////////////////

// CSR Address Definitions
`define CSR_RDCYCLE_LOWER    12'hC00
`define CSR_RDTIME_LOWER     12'hC01
`define CSR_RDINSTRET_LOWER  12'hC02
`define CSR_MHARTID          12'hF14
`define CSR_RDCYCLE_UPPER    12'hC80
`define CSR_RDTIME_UPPER     12'hC81
`define CSR_RDINSTRET_UPPER  12'hC82
    
module csr(
    input wire clk,
    input wire res,
    input wire [11:0] csr_addr,      // CSR address from instruction[31:20]
    output reg [31:0] csr_data_out,  // CSR value read out
    input wire csr_write,            // Write enable (unused for read-only CSRs)
    input wire [31:0] csr_data_in,   // Data to write (unused for read-only CSRs)
    input wire instr_valid           // Instruction completion signal
);

    // Parameters
    parameter HART_ID = 32'd0;  // Hardware thread ID (0 for single-core)

    // 64-bit Counter Registers
    reg [63:0] RDCYCLE;    // Cycle counter - increments every clock cycle
    reg [63:0] RDTIME;     // Time counter - increments every clock cycle
    reg [63:0] RDINSTRET;  // Instruction counter - increments on instruction completion

    //==========================================================================
    // Counter Logic
    //==========================================================================
    always @(posedge clk) begin
        if (res) begin
            RDCYCLE   <= 64'd0;
            RDTIME    <= 64'd0;
            RDINSTRET <= 64'd0;
        end else begin
            // Cycle and time counters always increment
            RDCYCLE <= RDCYCLE + 64'd1;
            RDTIME  <= RDTIME + 64'd1;
            
            // Instruction counter only increments when an instruction completes
            if (instr_valid) begin
                RDINSTRET <= RDINSTRET + 64'd1;
            end
        end
    end

    //==========================================================================
    // CSR Read Logic
    //==========================================================================
    always @(*) begin
        case (csr_addr)
            // RDCYCLE - Cycle counter
            `CSR_RDCYCLE_LOWER:  csr_data_out = RDCYCLE[31:0];
            `CSR_RDCYCLE_UPPER:  csr_data_out = RDCYCLE[63:32];
            
            // RDTIME - Time counter  
            `CSR_RDTIME_LOWER:   csr_data_out = RDTIME[31:0];
            `CSR_RDTIME_UPPER:   csr_data_out = RDTIME[63:32];

            // RDINSTRET - Instructions retired counter
            `CSR_RDINSTRET_LOWER: csr_data_out = RDINSTRET[31:0];
            `CSR_RDINSTRET_UPPER: csr_data_out = RDINSTRET[63:32];

            // MHARTID - Hardware thread ID (read-only, returns core ID)
            `CSR_MHARTID:        csr_data_out = HART_ID;

            // Non-existent CSR - return 0
            default:             csr_data_out = 32'h00000000;
        endcase
    end

endmodule