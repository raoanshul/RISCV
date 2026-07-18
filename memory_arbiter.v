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

module memory_arbiter(
    input wire clk,
    input wire rst,

    //=========================================================================
    // Core 0 Data Interface (from Core 0)
    //=========================================================================
    input  wire        data_req_0,
    input  wire        data_write_enable_0,
    input  wire [31:0] data_adr_0,
    input  wire [31:0] data_write_0,
    input  wire [3:0]  data_be_0,
    output wire        data_gnt_0,
    output wire        data_r_valid_0,
    output wire [31:0] data_read_0,

    //=========================================================================
    // Core 0 Instruction Interface (from Cache 0)
    //=========================================================================
    input  wire        instr_req_0,
    input  wire [31:0] instr_adr_0,
    output wire        instr_gnt_0,
    output wire        instr_r_valid_0,
    output wire [31:0] instr_read_0,

    //=========================================================================
    // Core 1 Data Interface (from Core 1)
    //=========================================================================
    input  wire        data_req_1,
    input  wire        data_write_enable_1,
    input  wire [31:0] data_adr_1,
    input  wire [31:0] data_write_1,
    input  wire [3:0]  data_be_1,
    output wire        data_gnt_1,
    output wire        data_r_valid_1,
    output wire [31:0] data_read_1,

    //=========================================================================
    // Core 1 Instruction Interface (from Cache 1)
    //=========================================================================
    input  wire        instr_req_1,
    input  wire [31:0] instr_adr_1,
    output wire        instr_gnt_1,
    output wire        instr_r_valid_1,
    output wire [31:0] instr_read_1,

    //=========================================================================
    // Memory Interface: Arbiter -> PULPus SoC
    //=========================================================================
    output reg         data_req,
    output reg         data_write_enable,
    output reg  [31:0] data_adr,
    output reg  [31:0] data_write,
    output reg  [3:0]  data_be,
    output reg         instr_req,
    output reg  [31:0] instr_adr,

    //=========================================================================
    // Memory Interface: PULPus SoC -> Arbiter
    //=========================================================================
    input  wire        data_gnt,
    input  wire [31:0] data_read,
    input  wire        data_r_valid,
    input  wire        instr_gnt,
    input  wire [31:0] instr_read,
    input  wire        instr_r_valid
);

    //=========================================================================
    // Data Bus Arbitration State Machine
    //=========================================================================
    // States
    localparam DATA_IDLE      = 2'd0;
    localparam DATA_CORE0_ACT = 2'd1;  // Core 0 transaction active
    localparam DATA_CORE1_ACT = 2'd2;  // Core 1 transaction active

    reg [1:0] data_state, data_state_next;

    // State register
    always @(posedge clk or posedge rst) begin
        if (rst)
            data_state <= DATA_IDLE;
        else
            data_state <= data_state_next;
    end

    // Next state logic for data bus
    always @(*) begin
        data_state_next = data_state;
        case (data_state)
            DATA_IDLE: begin
                if (data_req_0)
                    data_state_next = DATA_CORE0_ACT;
                else if (data_req_1)
                    data_state_next = DATA_CORE1_ACT;
            end
            DATA_CORE0_ACT: begin
                if (data_r_valid || (data_gnt && data_write_enable_0))
                    data_state_next = DATA_IDLE;
            end
            DATA_CORE1_ACT: begin
                if (data_r_valid || (data_gnt && data_write_enable_1))
                    data_state_next = DATA_IDLE;
            end
            default: data_state_next = DATA_IDLE;
        endcase
    end

    // Data bus output mux
    always @(*) begin
        // Defaults
        data_req          = 1'b0;
        data_write_enable = 1'b0;
        data_adr          = 32'b0;
        data_write        = 32'b0;
        data_be           = 4'b0;

        case (data_state)
            DATA_IDLE: begin
                if (data_req_0) begin
                    data_req          = data_req_0;
                    data_write_enable = data_write_enable_0;
                    data_adr          = data_adr_0;
                    data_write        = data_write_0;
                    data_be           = data_be_0;
                end else if (data_req_1) begin
                    data_req          = data_req_1;
                    data_write_enable = data_write_enable_1;
                    data_adr          = data_adr_1;
                    data_write        = data_write_1;
                    data_be           = data_be_1;
                end
            end
            DATA_CORE0_ACT: begin
                data_req          = data_req_0;
                data_write_enable = data_write_enable_0;
                data_adr          = data_adr_0;
                data_write        = data_write_0;
                data_be           = data_be_0;
            end
            DATA_CORE1_ACT: begin
                data_req          = data_req_1;
                data_write_enable = data_write_enable_1;
                data_adr          = data_adr_1;
                data_write        = data_write_1;
                data_be           = data_be_1;
            end
        endcase
    end

    // Route data responses back to correct core
    assign data_gnt_0     = (data_state == DATA_CORE0_ACT || (data_state == DATA_IDLE && data_req_0)) ? data_gnt : 1'b0;
    assign data_gnt_1     = (data_state == DATA_CORE1_ACT || (data_state == DATA_IDLE && !data_req_0 && data_req_1)) ? data_gnt : 1'b0;
    assign data_r_valid_0 = (data_state == DATA_CORE0_ACT) ? data_r_valid : 1'b0;
    assign data_r_valid_1 = (data_state == DATA_CORE1_ACT) ? data_r_valid : 1'b0;
    assign data_read_0    = data_read;  // Data is broadcast, validity checked by the respective data_r_valid of the proc
    assign data_read_1    = data_read;

    //=========================================================================
    // Instruction Bus Arbitration State Machine
    //=========================================================================
    localparam INSTR_IDLE      = 2'd0;
    localparam INSTR_CORE0_ACT = 2'd1;
    localparam INSTR_CORE1_ACT = 2'd2;

    reg [1:0] instr_state, instr_state_next;

    // State register
    always @(posedge clk or posedge rst) begin
        if (rst)
            instr_state <= INSTR_IDLE;
        else
            instr_state <= instr_state_next;
    end

    // Next state logic for instruction bus
    always @(*) begin
        instr_state_next = instr_state;
        case (instr_state)
            INSTR_IDLE: begin
                if (instr_req_0)
                    instr_state_next = INSTR_CORE0_ACT;
                else if (instr_req_1)
                    instr_state_next = INSTR_CORE1_ACT;
            end
            INSTR_CORE0_ACT: begin
                if (instr_r_valid)
                    instr_state_next = INSTR_IDLE;
            end
            INSTR_CORE1_ACT: begin
                if (instr_r_valid)
                    instr_state_next = INSTR_IDLE;
            end
            default: instr_state_next = INSTR_IDLE;
        endcase
    end

    // Instruction bus output mux
    always @(*) begin
        instr_req = 1'b0;
        instr_adr = 32'b0;

        case (instr_state)
            INSTR_IDLE: begin
                if (instr_req_0) begin
                    instr_req = instr_req_0;
                    instr_adr = instr_adr_0;
                end else if (instr_req_1) begin
                    instr_req = instr_req_1;
                    instr_adr = instr_adr_1;
                end
            end
            INSTR_CORE0_ACT: begin
                instr_req = instr_req_0;
                instr_adr = instr_adr_0;
            end
            INSTR_CORE1_ACT: begin
                instr_req = instr_req_1;
                instr_adr = instr_adr_1;
            end
        endcase
    end

    // Route instruction responses back to correct core
    assign instr_gnt_0     = (instr_state == INSTR_CORE0_ACT || (instr_state == INSTR_IDLE && instr_req_0)) ? instr_gnt : 1'b0;
    assign instr_gnt_1     = (instr_state == INSTR_CORE1_ACT || (instr_state == INSTR_IDLE && !instr_req_0 && instr_req_1)) ? instr_gnt : 1'b0;
    assign instr_r_valid_0 = (instr_state == INSTR_CORE0_ACT) ? instr_r_valid : 1'b0;
    assign instr_r_valid_1 = (instr_state == INSTR_CORE1_ACT) ? instr_r_valid : 1'b0;
    assign instr_read_0    = instr_read;
    assign instr_read_1    = instr_read;

endmodule