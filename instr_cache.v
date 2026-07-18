module instr_cache #(
    parameter LOG_SIZE = 6
) (
    input wire clk,
    input wire res,
    
    // Interface between processor and cache
    input wire        cached_instr_req,
    input wire [31:0] cached_instr_adr,
    output reg        cached_instr_gnt,
    output reg        cached_instr_rvalid,
    output reg [31:0] cached_instr_read,
    
    // Interface between cache and main memory
    output reg        instr_req,
    output reg [31:0] instr_adr,
    input wire        instr_gnt,
    input wire        instr_rvalid,
    input wire [31:0] instr_read
);

    // Cache parameters
    localparam CACHE_LINES = 2 ** LOG_SIZE;                                                 // 2^6 = 64 lines
    localparam INDEX_BITS = LOG_SIZE;                                                       // log2(64) = 6
    localparam OFFSET_BITS = 2;                                                             // log2(4 bytes) = 2
    localparam TAG_BITS = CACHE_LINES - INDEX_BITS - OFFSET_BITS;                           // 32 - 6 - 2 = 24 bits for tag
    localparam DATA_WIDTH = 32;                                                             // 32 bits per cache line
    
    // Cache storage
    reg [31:0] data_lines [0:CACHE_LINES-1];        // Cache line data (32 bits each)
    reg [TAG_BITS-1:0] tags [0:CACHE_LINES-1];      // Cache tags (24 bits each)
    reg [CACHE_LINES-1:0] valids;                   // Valid bits (1 per line)

    localparam IDLE = 2'd0, WAIT_MEMORY = 2'd1, STATE_HIT = 2'd2;
    reg [1:0]current_state, next_state;
    
    wire [INDEX_BITS-1:0] index;
    wire [TAG_BITS-1:0] tag;
    wire [OFFSET_BITS-1:0] offset;
    
    assign offset = cached_instr_adr[OFFSET_BITS-1:0];                          // bits [1:0]
    assign index = cached_instr_adr[INDEX_BITS + OFFSET_BITS - 1:OFFSET_BITS];  // bits [7:2]
    assign tag = cached_instr_adr[DATA_WIDTH-1:INDEX_BITS + OFFSET_BITS];       // bits [31:8]
    
    wire hit;       
    assign hit = valids[index] && (tags[index] == tag);
    reg instr_gnt_rcd;
    
    always @(posedge clk) begin
        if (res) begin
            current_state <= IDLE;
            valids <= 64'b0;
        end
        else begin
            current_state <= next_state;
            instr_gnt_rcd <= instr_gnt;
            if (current_state == WAIT_MEMORY && instr_rvalid) begin
                data_lines[index] <= instr_read;
                tags[index] <= tag;
                valids[index] <= 1'b1;
            end
        end
    end
    
    always @(*) begin
        cached_instr_gnt = 1'b0;
        cached_instr_rvalid = 1'b0;
        cached_instr_read = 32'b0;
        instr_req = 1'b0;
        instr_adr = 32'b0;
        instr_adr = cached_instr_adr;

        case (current_state)
            IDLE: begin
                if (cached_instr_req && hit) begin
                    cached_instr_gnt = 1'b1;
                    next_state = STATE_HIT;
                end
                else if (cached_instr_req && !hit) begin
                    cached_instr_gnt = 1'b1;
                    instr_adr = cached_instr_adr;
                    instr_req = 1'b1;
                    next_state = WAIT_MEMORY;
                end
                else begin                
                    next_state = IDLE;
                end
            end
            STATE_HIT: begin
                cached_instr_rvalid = 1'b1;
                cached_instr_read = data_lines[index];
                next_state = IDLE;
            end
            WAIT_MEMORY: begin
                if (!instr_gnt_rcd) begin
                    instr_req = 1;
                end
                if (instr_rvalid) begin
                    cached_instr_rvalid = 1'b1;
                    cached_instr_read = instr_read;
                    next_state = IDLE;
                end
                else begin                    
                    next_state = WAIT_MEMORY;
                end
            end
            
            default: begin
                next_state = IDLE;
            end
        endcase
    end

endmodule