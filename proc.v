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

`define OPCODE_CSRRS 7'h73

module proc #(parameter MHARTID = 0)(
    input clk,
    input res,

    // Instruction memory interface
    input  [31:0] instr_read,
    output [31:0] instr_adr,
    output        instr_req,
    input         instr_gnt,
    input         instr_r_valid,

    // Data memory interface
    input  [31:0] data_read,
    output [31:0] data_write,
    output [31:0] data_adr,
    output        data_req,
    input         data_gnt,
    input         data_r_valid,
    output        data_write_enable,
    output [3:0]  data_be,

    // Interrupt interface
    input         irq,
    input  [4:0]  irq_id,
    output        irq_ack,
    output [4:0]  irq_ack_id
);

    //==========================================================================
    // Internal Signals 
    //==========================================================================

    // Program Counter
    wire pc_enable;
    wire [31:0] jmp_address;

    // Register File
    wire [31:0] rd_val;
    wire [31:0] rs1_val;
    wire [31:0] rs2_val;

    // ALU
    wire [31:0] alu_out;
    wire CMP;
    wire [5:0] alu_sel;

    // Immediate Generator
    wire [31:0] imm_val;

    // Multiplexer Outputs
    wire [31:0] mux_alu1_y;
    wire [31:0] mux_alu_irq_y;
    wire [31:0] mux_alu2_y;
    wire [31:0] mux_alu3_y;
    wire [31:0] mux_adder_y;
    wire [31:0] mux_alu_pcin_y;
    wire [31:0] mux_alu_pcin_mret_y;
    wire [31:0] mux_pc_mode;
    wire [31:0] mux_pc_address;
    wire [31:0] mux_mhart_y;

    // Control Signals
    wire [3:0] alu_op;
    wire reg_write;
    wire mem_to_reg;
    wire [1:0] alu_src;
    wire jmp_adr_enable;
    wire interrupt_request_enable;
    wire interrupt_return;
    wire mode;
    wire latch_pc;
    wire [31:0] latched_pc;

    // Instruction Fields (latched)
    wire [31:0] instr_read_latched;
    wire [31:0] backup_register;

    // Instruction field extraction
    wire [6:0] opcode;
    wire [4:0] rd;
    wire [2:0] funct3;
    wire [4:0] rs1;
    wire [4:0] rs2;
    wire [6:0] funct7;

    assign opcode = instr_read_latched[6:0];
    assign rd     = instr_read_latched[11:7];
    assign funct3 = instr_read_latched[14:12];
    assign rs1    = instr_read_latched[19:15];
    assign rs2    = instr_read_latched[24:20];
    assign funct7 = instr_read_latched[31:25];

    //==========================================================================
    // Instruction Latching
    //==========================================================================
    wire [31:0] instr_next;
    wire        instr_en;

    assign instr_next = (interrupt_request_enable || interrupt_return) ? 32'b0 : instr_read;
    assign instr_en   = interrupt_request_enable ||
    interrupt_return ||
    instr_r_valid;
    
    REG_DRE_32 u_instr_latch (
        .D      (instr_next),
        .Q      (instr_read_latched),
        .CLK    (clk),
        .RES    (res),
        .ENABLE (instr_en)
    );

    // Backup register for interrupt return address
    REG_DRE_32 u_backup (
        .D      (instr_adr),
        .Q      (backup_register),
        .CLK    (clk),
        .RES    (res),
        .ENABLE (interrupt_request_enable)
    );
    
    //==========================================================================
    // MHARTID Enable for CSSR (we need this only for routing the core id in cases when csr value is 0xF14)
    //==========================================================================
    wire mhartid_en = ((instr_read_latched[31:20] == 12'hF14) && opcode == 7'h73) ? 1'b1: 1'b0 ;
    
    
    //==========================================================================
    // Unaligned Memory Access
    //==========================================================================

    // Address offset (n = addr[1:0])
    wire [1:0] addr_offset;
    assign addr_offset = alu_out[1:0];

    // Aligned addresses
    wire [31:0] aligned_addr;
    wire [31:0] aligned_addr_plus4;
    assign aligned_addr       = {alu_out[31:2], 2'b00};
    assign aligned_addr_plus4 = aligned_addr + 32'd4;

    // Control signals from ctrl
    wire second_access;
    wire latch_first_data;
    wire needs_second_access;

    // Internal data signals
    wire [3:0]  data_be_1;
    wire [3:0]  data_be_2;
    wire [31:0] store_data_rotated;
    wire [31:0] first_read_data;
    wire [31:0] load_data_A;
    wire [31:0] load_data_final;
    
    //==========================================================================
    // rd_val Register
    //==========================================================================
    REG_DRE_32 u_rd_val (
        .D      (mux_mhart_y),
        .Q      (rd_val),
        .CLK    (clk),
        .RES    (res),
        .ENABLE (1'b1)
    );
    
    //==========================================================================
    // JALR and JAL (need a register for latching the 
    // jumpaddress calculated by the external adder, so that the PC gets the 
    // correct address to jump during register writeback i.e. when pc_enable = 1)
    //==========================================================================
    
    // Latched PC for JAL/JALR
    REG_DRE_32 u_pc_latch (
        .D      (jmp_address),
        .Q      (latched_pc),
        .CLK    (clk),
        .RES    (res),
        .ENABLE (latch_pc)
    );

    // MUX used to generate the mode signal for PC (either for branch or JAL/JALR)
    MUX_2x1_32 mux_mode_pc (
        .I0({31'b0, CMP}),
        .I1(32'd1),
        .S(mode),
        .Y(mux_pc_mode)
    );
    
    // MUX used to select between the jump address provided my mux_alu_pc_in and latched pc register
    MUX_2x1_32 mux_address_pc(
        .I0(mux_alu_pcin_mret_y),
        .I1(latched_pc),
        .S(mode),
        .Y(mux_pc_address)
    );
    
    //==========================================================================
    // Program Counter
    //==========================================================================
    
    program_counter program_counter (
        .D      (mux_pc_address),
        .MODE   (mux_pc_mode[0]),
        .ENABLE (pc_enable),
        .RES    (res),
        .CLK    (clk),
        .PC_OUT (instr_adr)
    );

    //==========================================================================
    // Register File
    //==========================================================================
    register_set register_file (
        .D(rd_val),
        .A_D(rd),
        .A_Q0(rs1),
        .A_Q1(rs2),
        .write_enable(reg_write),
        .res(res),
        .clk(clk),
        .Q0(rs1_val),
        .Q1(rs2_val)
    );

    //==========================================================================
    // Immediate Generator
    //==========================================================================
    imm_gen imm_gen (
        .instr_read(instr_read_latched),
        .Q(imm_val)
    );

    //==========================================================================
    // Control Unit
    //==========================================================================
    ctrl ctrl (
        .clk(clk),
        .reset(res),
        .opcode(opcode),
        .funct3(funct3),
        .instr_req(instr_req),
        .instr_gnt(instr_gnt),
        .instr_r_valid(instr_r_valid),
        .data_gnt(data_gnt),
        .data_r_valid(data_r_valid),
        .data_req(data_req),
        .irq(irq),
        .alu_op(alu_op),
        .alu_src(alu_src),
        .reg_write(reg_write),
        .pc_enable(pc_enable),
        .mem_write_enable(data_write_enable),
        .jmp_adr_enable(jmp_adr_enable),
        .mem_to_reg(mem_to_reg),
        .interrupt_request_enable(interrupt_request_enable),
        .irq_ack(irq_ack),
        .interrupt_return(interrupt_return),
        .latch_pc(latch_pc),
        .mode(mode),
        .needs_second_access(needs_second_access),
        .second_access(second_access),
        .latch_first_data(latch_first_data)
    );

    //==========================================================================
    // Multiplexers
    //==========================================================================
    
    // MUX1: Select between rs1 and PC (for AUIPC)
    MUX_2x1_32 mux_alu1 (
        .I0(rs1_val),
        .I1(instr_adr),
        .S(alu_src[0]),
        .Y(mux_alu1_y)
    );
    
    // MUX for interrupt: select between normal ALU input and IRQ ID
    MUX_2x1_32 mux_alu_irq (
        .I0(mux_alu1_y),
        .I1({27'b0, irq_id}),
        .S(interrupt_request_enable),
        .Y(mux_alu_irq_y)
    );

    // MUX for PC input during interrupt
    MUX_2x1_32 mux_alu_pcin (
        .I0(jmp_address),
        .I1(alu_out),
        .S(interrupt_request_enable),
        .Y(mux_alu_pcin_y)
    );
    
    // MUX for MRET: select backup register on interrupt return
    MUX_2x1_32 mux_alu_pcin_mret (
        .I0(mux_alu_pcin_y),
        .I1(backup_register),
        .S(interrupt_return),
        .Y(mux_alu_pcin_mret_y)
    );
    
    // MUX2: Select between rs2 and immediate value
    MUX_2x1_32 mux_alu2 (
        .I0(rs2_val),
        .I1(imm_val),
        .S(alu_src[1]),
        .Y(mux_alu2_y)
    );
    
    // MUX3: Select between ALU output and data memory output
    MUX_2x1_32 mux_alu3 (
        .I0(alu_out),
        .I1(load_data_final),
        .S(mem_to_reg),
        .Y(mux_alu3_y)
    );
    
    // MUX for selecting MHARTID in case of csrrs when csr value is 0xF14 (for core id)
    MUX_2x1_32 mux_mhart(
        .I0(mux_alu3_y),
        .I1(MHARTID),
        .S(mhartid_en),
        .Y(mux_mhart_y)       
    );
    // MUX4: Select between rs1 and PC for jump address calculation
    MUX_2x1_32 mux_alu4 (
        .I0(rs1_val),
        .I1(instr_adr),
        .S(jmp_adr_enable),
        .Y(mux_adder_y)
    );

    //==========================================================================
    // ALU Control
    //==========================================================================
    alu_ctrl alu_ctrl (
        .funct_3(funct3),
        .funct_7(funct7),
        .aluop(alu_op),
        .alu_sel(alu_sel)
    );

    //==========================================================================
    // Jump Address Adder
    //==========================================================================
    adder adder (
        .A(mux_adder_y),
        .B(imm_val),
        .Q(jmp_address)
    );

    //==========================================================================
    // Main ALU
    //==========================================================================
    alu alu (
        .A(mux_alu_irq_y),
        .B(mux_alu2_y),
        .S(alu_sel),
        .Q(alu_out),
        .CMP(CMP)
    );

    //==========================================================================
    // Data Memory Interface
    //==========================================================================
    assign data_write = store_data_rotated;
    assign data_adr   = second_access ? aligned_addr_plus4 : aligned_addr;
    assign data_be    = second_access ? data_be_2 : data_be_1;
    assign irq_ack_id = irq_id;


    data_be_generator data_be_generator(
        .n(alu_out[1:0]),
        .opcode(opcode),
        .funct3(funct3),
        .data_be_1(data_be_1),
        .data_be_2(data_be_2),
        .second_access(needs_second_access)
    );

    assign load_data_A = needs_second_access ? first_read_data : data_read;

    load_data u_load_data (
        .n(addr_offset),
        .funct3(funct3),
        .A(load_data_A), // using first_read_data through the mux load_data_A
        .B(data_read),
        .data_out(load_data_final)
    );

    store_data u_store_data (
        .n(addr_offset),
        .funct3(funct3),
        .W(rs2_val),
        .data_out(store_data_rotated)
    );

    REG_DRE_32 u_first_read_latch (
        .D(data_read),
        .Q(first_read_data),
        .CLK(clk),
        .RES(res),
        .ENABLE(latch_first_data)
    );

endmodule
