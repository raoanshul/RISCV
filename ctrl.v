`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/19/2025 02:02:37 PM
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


`define OPCODE_OP    7'h33
`define OPCODE_OPIMM 7'h13
`define OPCODE_STORE 7'h23
`define OPCODE_LOAD  7'h03
`define OPCODE_BRANCH 7'h63
`define OPCODE_JALR  7'h67
`define OPCODE_JAL   7'h6f
`define OPCODE_AUIPC 7'h17
`define OPCODE_LUI   7'h37
`define OPCODE_MRET  7'h73
`define OPCODE_CSRRS 7'h73

module ctrl (
    input  wire        clk,
    input  wire        reset,
    input  wire [6:0]  opcode,
    input  wire [2:0]  funct3,
    input  wire        instr_gnt,
    input  wire        instr_r_valid,
    input  wire        data_gnt,
    input  wire        data_r_valid,
    input  wire        irq,
    output reg         instr_req,
    output reg         data_req,             
    output reg         pc_enable,             // enable signal for the program counter
    output reg [1:0]   alu_src,               // select for the mux that selects the between alu_src[0] => rs1 and pc and alu_src[1] => rs2 and imm value
    output reg [3:0]   alu_op,                // select signal for the alu_ctrl unit
    output reg         reg_write,             // reg_write enable signal to for writing into the register file
    output reg         mem_write_enable,      // enable signal for writing to memory (write_enable)
    output reg         jmp_adr_enable,        // select signal for the mux responsbile for loading the address into pc 
    output reg         mem_to_reg,            // select signal for the mux responsible for writing the value loaded from memory into register file   
    output reg         interrupt_request_enable,
    output reg         irq_ack,
    output reg         interrupt_return,     
    output reg         latch_pc,             // latching pc value during the ALU EXECUTE state so that we are able to jump to the address calculated by the external adder
    output reg         mode,                // We use this for setting the mode for PC only for JAL and JALR 
    input              needs_second_access, // We use this to jump to second load or store state in case of unaligned memory
    output reg         second_access,      // Needed for packing the two register value read 
    output reg         latch_first_data    // We use this for latching the first word/byte loaded in case of unaligned memory access
);

    // FSM states
    localparam INSTR_FETCH             = 5'd0;
    localparam WAIT_FOR_INSTR_MEMORY   = 5'd1;
    localparam INSTR_DECODE            = 5'd2;
    localparam ALU_EXECUTE_RTYPE       = 5'd3;
    localparam ALU_EXECUTE_ITYPE       = 5'd4;
    localparam ALU_EXECUTE_LUI         = 5'd5;
    localparam ALU_EXECUTE_AUIPC       = 5'd6;
    localparam ALU_EXECUTE_BRANCH      = 5'd7;
    localparam ALU_EXECUTE_JAL         = 5'd8;
    localparam ALU_EXECUTE_JALR        = 5'd9;
    localparam ALU_EXECUTE_STORE       = 5'd10;
    localparam ALU_EXECUTE_LOAD        = 5'd11;
    localparam WRITE_MEMORY            = 5'd12;
    localparam REGISTER_WRITEBACK      = 5'd14;
    localparam POST_WRITE_MEMORY       = 5'd15;
    localparam READ_DATA_MEMORY        = 5'd16;
    localparam REGISTER_WRITEBACK_LOAD = 5'd17;
    localparam INTERRUPT_HANDLING      = 5'd18;
    localparam ALU_EXECUTE_MRET        = 5'd19;
    localparam ALU_EXECUTE_CSRRS       = 5'd20;
    localparam WRITE_MEMORY_2        = 5'd22; // Second write access
    localparam POST_WRITE_MEMORY_2   = 5'd23;
    localparam READ_DATA_MEMORY_2    = 5'd24; // Second read access
    localparam WAIT_READ_DATA_2      = 5'd25;

    reg [4:0] curr_state, next_state;

    // Flag to check if an Interrupt is being serviced
    reg irq_progress;

    // This is used to avoid latches, so that when we transition from state to another we do not create a latch for irq_progress 
    reg irq_progress_next;

    // Flag for JAL and JALR (needed by the program counter mux)
    reg prev_state_JAL_JALR;

    // This is used to avoid latches, so that when we transition from state to another we do not create a latch for prev_state_JAL_JALR 
    reg prev_state_JAL_JALR_next;


    //==========================================================
    // State + irq_progress registers (asynchronous reset)
    //==========================================================
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            curr_state          <= INSTR_FETCH;
            irq_progress        <= 1'b0;
            prev_state_JAL_JALR <= 1'b0;
        end else begin
            curr_state          <= next_state;
            irq_progress        <= irq_progress_next;
            prev_state_JAL_JALR <= prev_state_JAL_JALR_next;
        end
    end

    //==========================================================
    // Next-state logic
    //==========================================================
    always @* begin
        next_state               = curr_state;   // To ensure we stay in the same state
        irq_progress_next        = irq_progress; // To ensure we have flag that suggests the interrupt program is in progress
        prev_state_JAL_JALR_next = prev_state_JAL_JALR; // 

        case (curr_state)
            INSTR_FETCH: begin
                if (irq && !irq_progress) begin
                    next_state = INTERRUPT_HANDLING;
                end else if (instr_gnt) begin
                    next_state = WAIT_FOR_INSTR_MEMORY;
                end
            end

            WAIT_FOR_INSTR_MEMORY: begin
                if (instr_r_valid)
                    next_state = INSTR_DECODE;
            end

            INTERRUPT_HANDLING: begin
                next_state        = INSTR_FETCH;
                irq_progress_next = 1'b1;
            end


            INSTR_DECODE: begin
                case (opcode)
                    `OPCODE_OP:     next_state = ALU_EXECUTE_RTYPE;
                    `OPCODE_OPIMM:  next_state = ALU_EXECUTE_ITYPE;
                    `OPCODE_LUI:    next_state = ALU_EXECUTE_LUI;
                    `OPCODE_AUIPC:  next_state = ALU_EXECUTE_AUIPC;
                    `OPCODE_BRANCH: next_state = ALU_EXECUTE_BRANCH;
                    `OPCODE_JAL:    next_state = ALU_EXECUTE_JAL;
                    `OPCODE_JALR:   next_state = ALU_EXECUTE_JALR;
                    `OPCODE_STORE:  next_state = ALU_EXECUTE_STORE;
                    `OPCODE_LOAD:   next_state = ALU_EXECUTE_LOAD;
                    7'h73: begin
                        if(funct3 == 3'b000) // MRET
                            next_state = ALU_EXECUTE_MRET;
                        else // CSRRS
                            next_state = ALU_EXECUTE_CSRRS;
                    end


                    default:        next_state = INSTR_FETCH;
                endcase
            end

            ALU_EXECUTE_RTYPE:  next_state = REGISTER_WRITEBACK;

            ALU_EXECUTE_ITYPE:  next_state = REGISTER_WRITEBACK;

            ALU_EXECUTE_LUI:    next_state = REGISTER_WRITEBACK;
            ALU_EXECUTE_AUIPC:  next_state = REGISTER_WRITEBACK;
            ALU_EXECUTE_BRANCH: next_state = INSTR_FETCH;

            ALU_EXECUTE_JAL: begin
                next_state               = REGISTER_WRITEBACK;
                prev_state_JAL_JALR_next = 1'b1;
            end

            ALU_EXECUTE_JALR: begin
                next_state               = REGISTER_WRITEBACK;
                prev_state_JAL_JALR_next = 1'b1;
            end

            ALU_EXECUTE_STORE: next_state = WRITE_MEMORY;
            ALU_EXECUTE_LOAD: begin
                if (data_gnt)
                    next_state = READ_DATA_MEMORY;
                else
                    next_state = ALU_EXECUTE_LOAD;
            end
            ALU_EXECUTE_MRET: begin
                next_state        = INSTR_FETCH;
                irq_progress_next = 1'b0;
            end

            ALU_EXECUTE_CSRRS: begin
                 if (data_gnt)
                    next_state = READ_DATA_MEMORY;
                else
                    next_state = ALU_EXECUTE_CSRRS;
            end

            WRITE_MEMORY: begin
                if (data_gnt) begin
                    if (needs_second_access)
                        next_state = WRITE_MEMORY_2;
                    else
                        next_state = POST_WRITE_MEMORY;
                end else
                    next_state = WRITE_MEMORY;
            end

            WRITE_MEMORY_2: begin
                if (data_gnt)
                    next_state = POST_WRITE_MEMORY_2;
                else
                    next_state = WRITE_MEMORY_2;
            end

            POST_WRITE_MEMORY_2: begin
                next_state = INSTR_FETCH;
            end

            READ_DATA_MEMORY: begin
                if (data_r_valid) begin
                    if (needs_second_access)
                        next_state = READ_DATA_MEMORY_2;
                    else
                        next_state = REGISTER_WRITEBACK_LOAD;
                end else
                    next_state = READ_DATA_MEMORY;
            end

            WAIT_READ_DATA_2: begin
                if (data_r_valid)
                    next_state = REGISTER_WRITEBACK_LOAD;
                else
                    next_state = WAIT_READ_DATA_2;
            end

            READ_DATA_MEMORY_2: begin
                if (data_gnt)
                    next_state = WAIT_READ_DATA_2;
                else
                    next_state = READ_DATA_MEMORY_2;
            end

            POST_WRITE_MEMORY:            next_state = INSTR_FETCH;

            REGISTER_WRITEBACK_LOAD: next_state = INSTR_FETCH;

            REGISTER_WRITEBACK: begin
                next_state               = INSTR_FETCH;
                prev_state_JAL_JALR_next = 1'b0;
            end

            default: begin
                next_state               = INSTR_FETCH;
                irq_progress_next        = 1'b0;
                prev_state_JAL_JALR_next = 1'b0;
            end
        endcase
    end

    //==========================================================
    // Output logic
    //==========================================================
    always @* begin
        // Default all outputs to 0
        instr_req                = 1'b0;
        data_req                 = 1'b0;
        pc_enable                = 1'b0;
        reg_write                = 1'b0;
        mem_write_enable         = 1'b0;
        mem_to_reg               = 1'b0;
        alu_src                  = 2'b00;
        alu_op                   = 4'b0000;
        interrupt_request_enable = 1'b0;
        irq_ack                  = 1'b0;
        jmp_adr_enable           = 1'b0;
        interrupt_return         = 1'b0;
        mode                     = 1'b0;
        latch_pc                 = 1'b0;
        second_access            = 1'b0;
        latch_first_data         = 1'b0;
        case (curr_state)
            //==================================================
            // INSTRUCTION FETCH 
            //==================================================
            INSTR_FETCH: begin
                if (!(irq && !irq_progress)) begin
                    instr_req = 1'b1;
                end
            end

            WAIT_FOR_INSTR_MEMORY: begin
                // No output needed during wait
            end

            //==================================================
            // INTERRUPT HANDLING
            //==================================================
            INTERRUPT_HANDLING: begin
                pc_enable                = 1'b1;
                alu_op                   = 4'b1110;
                interrupt_request_enable = 1'b1; // Needed by the MUX to select the irq_id as the input to the ALU
                irq_ack                  = 1'b1;
            end

            //==================================================
            // DECODE & EXECUTE
            //==================================================
            INSTR_DECODE: begin
                // Instruction latched
            end

            ALU_EXECUTE_RTYPE: begin
                alu_src = 2'b00;
                alu_op  = 4'b0001;
            end

            ALU_EXECUTE_ITYPE: begin
                alu_src = 2'b10;
                alu_op  = 4'b0010;
            end

            ALU_EXECUTE_LUI: begin
                alu_src = 2'b10;
                alu_op  = 4'b0101;
            end

            ALU_EXECUTE_AUIPC: begin
                alu_src = 2'b11;
                alu_op  = 4'b0110;
            end

            ALU_EXECUTE_BRANCH: begin
                pc_enable      = 1'b1;
                jmp_adr_enable = 1'b1;
                alu_src        = 2'b00;
                alu_op         = 4'b0100;
            end

            ALU_EXECUTE_JAL: begin
                jmp_adr_enable = 1'b1;
                alu_src        = 2'b11;
                alu_op         = 4'b0011;
                latch_pc       = 1'b1;
            end

            ALU_EXECUTE_JALR: begin
                alu_src  = 2'b11;
                alu_op   = 4'b1000;
                latch_pc = 1'b1;
            end

            ALU_EXECUTE_MRET: begin
                pc_enable        = 1'b1;
                alu_op           = 4'b1111;
                interrupt_return = 1'b1;
            end

            ALU_EXECUTE_CSRRS: begin
                data_req        = 1'b1;
                alu_src         = 2'b10;
                alu_op          = 4'b1111;
                second_access = 1'b0;
            end
          
            //==================================================
            // STORE PATH
            //==================================================
            ALU_EXECUTE_STORE: begin
                alu_src = 2'b10;
            end

            WRITE_MEMORY: begin
                data_req         = 1'b1;
                mem_write_enable = 1'b1;
                alu_src          = 2'b10;
                second_access    = 1'b0; // First access: use addr, data_be_1
            end

            WRITE_MEMORY_2: begin
                data_req         = 1'b1;
                mem_write_enable = 1'b1;
                alu_src          = 2'b10;
                second_access    = 1'b1; // Second access: use addr+4, data_be_2
            end

            POST_WRITE_MEMORY: begin
                pc_enable        = 1'b1;
                alu_src          = 2'b10;
            end

            POST_WRITE_MEMORY_2: begin
                pc_enable       = 1'b1;
                alu_src         = 2'b10;
            end

            //==================================================
            // LOAD PATH
            //==================================================
            ALU_EXECUTE_LOAD: begin
                data_req   = 1'b1;
                alu_src    = 2'b10;
                second_access = 1'b0;
            end

            READ_DATA_MEMORY: begin
                mem_to_reg = 1'b1;
                alu_src    = 2'b10;
                second_access    = 1'b0;
                latch_first_data = data_r_valid && needs_second_access;
            end

            READ_DATA_MEMORY_2: begin
                data_req      = 1'b1;
                alu_src       = 2'b10;
                second_access = 1'b1;
            end

            WAIT_READ_DATA_2: begin
                mem_to_reg    = 1'b1;
                alu_src       = 2'b10;
                second_access = 1'b1;
            end

            REGISTER_WRITEBACK_LOAD: begin
                mem_to_reg = 1'b1;
                reg_write  = 1'b1;
                pc_enable  = 1'b1;
                alu_src    = 2'b10;
            end

            //==================================================
            // REGISTER WRITEBACK 
            //==================================================
            REGISTER_WRITEBACK: begin
                pc_enable = 1'b1;
                reg_write = 1'b1;
                mode      = prev_state_JAL_JALR;
            end

            default: begin
                // All outputs already defaulted to 0
            end
        endcase
    end

endmodule