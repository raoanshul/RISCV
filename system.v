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


module system(
    /* BOARD SIGNALS */
    input         BOARD_CLK,
    input         BOARD_RESN,

    output  [3:0] BOARD_LED,
    output  [2:0] BOARD_LED_RGB0,
    output  [2:0] BOARD_LED_RGB1,

    input   [3:0] BOARD_BUTTON,
    input   [3:0] BOARD_SWITCH,

    output        BOARD_VGA_HSYNC,
    output        BOARD_VGA_VSYNC,
    output  [3:0] BOARD_VGA_R,
    output  [3:0] BOARD_VGA_B,
    output  [3:0] BOARD_VGA_G,
    input         BOARD_UART_RX,
    output        BOARD_UART_TX
);
 
    reg clk;
    wire cpu_clk, cpu_res, cache_res;  
    
    // Arbiter -> PULPus 
    wire [31:0] instr_read, instr_adr, data_read, data_write, data_adr;
    wire instr_req, instr_gnt, instr_r_valid, data_req, data_gnt, data_r_valid, data_write_enable;
    wire [3:0] data_be;
    
    // Interrupt signals from PULPus
    wire [4:0] irq_id;
    wire irq;

    // Core 0 instruction interface (proc -> cache0)
    wire        cached_instr_req_0;
    wire [31:0] cached_instr_adr_0;
    wire        cached_instr_gnt_0;
    wire        cached_instr_rvalid_0;
    wire [31:0] cached_instr_read_0;

    // Core 0 data interface (proc -> arbiter)
    wire        data_req_0;
    wire [31:0] data_adr_0;
    wire [31:0] data_write_0;
    wire        data_we_0;
    wire [3:0]  data_be_0;
    wire        data_gnt_0;
    wire        data_r_valid_0;
    wire [31:0] data_read_0;

    // Core 1 instruction interface (proc -> cache1)
    wire        cached_instr_req_1;
    wire [31:0] cached_instr_adr_1;
    wire        cached_instr_gnt_1;
    wire        cached_instr_rvalid_1;
    wire [31:0] cached_instr_read_1;

    // Core 1 data interface (proc -> arbiter)
    wire        data_req_1;
    wire [31:0] data_adr_1;
    wire [31:0] data_write_1;
    wire        data_we_1;
    wire [3:0]  data_be_1;
    wire        data_gnt_1;
    wire        data_r_valid_1;
    wire [31:0] data_read_1;


    // Cache0 -> arbiter (instruction memory interface)
    wire        instr_req_0;
    wire [31:0] instr_adr_0;
    wire        instr_gnt_0;
    wire        instr_r_valid_0;
    wire [31:0] instr_read_0;

    // Cache1 -> arbiter (instruction memory interface)
    wire        instr_req_1;
    wire [31:0] instr_adr_1;
    wire        instr_gnt_1;
    wire        instr_r_valid_1;
    wire [31:0] instr_read_1;

    // Interrupt signals for Core 0
    wire irq_ack_0;
    wire [4:0] irq_ack_id_0;
    
    // Interrupt signals for Core 0
    wire irq_ack_1;
    wire [4:0] irq_ack_id_1;
    
    proc#(.MHARTID(0)) core0 (
        .clk(cpu_clk),
        .res(cpu_res),

        // -------------------------
        // Instruction interface
        // -------------------------
        .instr_read    (cached_instr_read_0), // from cache0
        .instr_adr     (cached_instr_adr_0), // to cache0
        .instr_req     (cached_instr_req_0), // to cache0
        .instr_gnt     (cached_instr_gnt_0), // from cache0
        .instr_r_valid (cached_instr_rvalid_0), // from cache0
        
        
        // -------------------------
        // Data interface (to arbiter)
        // -------------------------
        .data_read        (data_read_0), // from arbiter
        .data_write       (data_write_0), // to arbiter
        .data_adr         (data_adr_0), // to arbiter
        .data_req         (data_req_0), // to arbiter
        .data_gnt         (data_gnt_0), // from arbiter
        .data_r_valid     (data_r_valid_0), // from arbiter
        .data_write_enable(data_we_0), // to arbiter
        .data_be          (data_be_0), // to arbiter


        // -------------------------
        // Interrupts 
        // -------------------------
        .irq        (irq), // from pulpus
        .irq_id     (irq_id), // from pulpus
        .irq_ack    (irq_ack_0), // to pulpus
        .irq_ack_id (irq_ack_id_0) // to pulpus
    );

    proc#(.MHARTID(1)) core1 (
        .clk(cpu_clk),
        .res(cpu_res),

        // -------------------------
        // Instruction interface
        // -------------------------
        .instr_read    (cached_instr_read_1), // from cache1
        .instr_adr     (cached_instr_adr_1), // to cache1
        .instr_req     (cached_instr_req_1), // to cache1
        .instr_gnt     (cached_instr_gnt_1), // from cache1
        .instr_r_valid (cached_instr_rvalid_1), // from cache1
        
        
        // -------------------------
        // Data interface (to arbiter)
        // -------------------------
        .data_read        (data_read_1), // from arbiter
        .data_write       (data_write_1), // to arbiter
        .data_adr         (data_adr_1), // to arbiter
        .data_req         (data_req_1), // to arbiter
        .data_gnt         (data_gnt_1), // from arbiter
        .data_r_valid     (data_r_valid_1), // from arbiter
        .data_write_enable(data_we_1), // to arbiter
        .data_be          (data_be_1), // to arbiter

        // -------------------------
        // Interrupts for core1
        // -------------------------
        .irq        (1'b0),
        .irq_id     (5'b0), 
        .irq_ack    (irq_ack_1), 
        .irq_ack_id (irq_ack_id_1) 
    );

    pulpus soc(
        //-------------------------
        // CLOCK / RESET
        //-------------------------
        .BOARD_CLK   (clk),
        .BOARD_RESN  (BOARD_RESN),

        //-------------------------
        // BOARD I/O
        //-------------------------
        .BOARD_LED       (BOARD_LED),
        .BOARD_LED_RGB0  (BOARD_LED_RGB0),
        .BOARD_LED_RGB1  (BOARD_LED_RGB1),
        .BOARD_BUTTON    (BOARD_BUTTON),
        .BOARD_SWITCH    (BOARD_SWITCH),
        .BOARD_VGA_HSYNC (BOARD_VGA_HSYNC),
        .BOARD_VGA_VSYNC (BOARD_VGA_VSYNC),
        .BOARD_VGA_R     (BOARD_VGA_R),
        .BOARD_VGA_B     (BOARD_VGA_B),
        .BOARD_VGA_G     (BOARD_VGA_G),
        .BOARD_UART_RX   (BOARD_UART_RX),
        .BOARD_UART_TX   (BOARD_UART_TX),

        //-------------------------
        // CORE CLOCK OUT
        //-------------------------
        .CPU_CLK   (cpu_clk),
        .CPU_RES   (cpu_res),
        .CACHE_RES (cache_res),

        //-------------------------
        // INSTRUCTION INTERFACE
        //-------------------------
        .INSTR_REQ    (instr_req), // CPU → pulpus
        .INSTR_GNT    (instr_gnt), // pulpus → CPU
        .INSTR_RVALID (instr_r_valid), // pulpus → CPU
        .INSTR_ADDR   (instr_adr), // CPU → pulpus
        .INSTR_RDATA  (instr_read), // pulpus → CPU

        //-------------------------
        // DATA INTERFACE
        //-------------------------
        .DATA_REQ    (data_req), // CPU → pulpus
        .DATA_GNT    (data_gnt), // pulpus → CPU
        .DATA_RVALID (data_r_valid), // pulpus → CPU
        .DATA_WE     (data_write_enable), // CPU → pulpus
        .DATA_BE     (data_be), // CPU → pulpus 
        .DATA_ADDR   (data_adr), // CPU → pulpus
        .DATA_WDATA  (data_write), // CPU → pulpus
        .DATA_RDATA  (data_read), // pulpus → CPU

        //-------------------------
        // INTERRUPTS
        //-------------------------
        .IRQ         (irq), // pulpus → CPU
        .IRQ_ID      (irq_id), // pulpus → CPU
        .IRQ_ACK     (irq_ack_0), // CPU → pulpus
        .IRQ_ACK_ID  (irq_ack_id_0) // CPU → pulpus
    );
    
    
    instr_cache cache_proc0(
        .clk(cpu_clk),
        .res(cpu_res),
        .cached_instr_req(cached_instr_req_0), 
        .cached_instr_adr(cached_instr_adr_0), 
        .cached_instr_gnt(cached_instr_gnt_0), 
        .cached_instr_rvalid(cached_instr_rvalid_0), 
        .cached_instr_read(cached_instr_read_0), 
        .instr_req(instr_req_0), 
        .instr_adr(instr_adr_0), 
        .instr_gnt(instr_gnt_0),          // from arbiter
        .instr_rvalid(instr_r_valid_0),   // from arbiter
        .instr_read(instr_read_0)         // from arbiter
    );

    instr_cache cache_proc1(
        .clk(cpu_clk),
        .res(cpu_res),
        .cached_instr_req(cached_instr_req_1), 
        .cached_instr_adr(cached_instr_adr_1), 
        .cached_instr_gnt(cached_instr_gnt_1), 
        .cached_instr_rvalid(cached_instr_rvalid_1), 
        .cached_instr_read(cached_instr_read_1), 
        .instr_req(instr_req_1), 
        .instr_adr(instr_adr_1), 
        .instr_gnt(instr_gnt_1),          // from arbiter
        .instr_rvalid(instr_r_valid_1),   // from arbiter
        .instr_read(instr_read_1)         // from arbiter
    );

    memory_arbiter arbiter(
        .clk(cpu_clk),
        .rst(cpu_res), 

        // Core 0 Data Interface
        .data_req_0(data_req_0),
        .data_write_enable_0(data_we_0),
        .data_adr_0(data_adr_0),
        .data_write_0(data_write_0),
        .data_be_0(data_be_0),
        .data_gnt_0(data_gnt_0),
        .data_r_valid_0(data_r_valid_0),
        .data_read_0(data_read_0),

        // Core 0 Instruction Interface (from cache0)
        .instr_req_0(instr_req_0),
        .instr_adr_0(instr_adr_0),
        .instr_gnt_0(instr_gnt_0),
        .instr_r_valid_0(instr_r_valid_0),
        .instr_read_0(instr_read_0),

        // Core 1 Data Interface
        .data_req_1(data_req_1),
        .data_write_enable_1(data_we_1),
        .data_adr_1(data_adr_1),
        .data_write_1(data_write_1),
        .data_be_1(data_be_1),
        .data_gnt_1(data_gnt_1),
        .data_r_valid_1(data_r_valid_1),
        .data_read_1(data_read_1),

        // Core 1 Instruction Interface (from cache1)
        .instr_req_1(instr_req_1),
        .instr_adr_1(instr_adr_1),
        .instr_gnt_1(instr_gnt_1),
        .instr_r_valid_1(instr_r_valid_1),
        .instr_read_1(instr_read_1),

        // Memory Interface Arbiter -> PULPus SoC
        .data_req(data_req),
        .data_write_enable(data_write_enable),
        .data_adr(data_adr),
        .data_write(data_write),
        .data_be(data_be),
        .instr_req(instr_req),
        .instr_adr(instr_adr),

        // Memory Interface PULPus SoC -> Arbiter
        .data_gnt(data_gnt),
        .data_read(data_read),
        .data_r_valid(data_r_valid),
        .instr_gnt(instr_gnt),
        .instr_read(instr_read),
        .instr_r_valid(instr_r_valid)
    );
    
    `ifdef XILINX_SIMULATOR
        initial
            begin
                clk=0;
            end
          always
            #5 clk=~clk;
        `else
            always @(BOARD_CLK)
            clk=BOARD_CLK;
        `endif
        
endmodule