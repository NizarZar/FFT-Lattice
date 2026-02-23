module async_fifo(
    input wire write_clk,
    input wire write_reset,
    input wire write_en,
    input wire read_clk,
    input wire read_en,
    input wire read_reset,
    input wire [7:0] data_in,
    
    output logic [7:0] data_out,
    output wire full, // almost full
    output wire empty, // almost empty
    output logic valid // check if it is valid to read
);

    logic [4:0] wr_i; // binary pointer for write
    logic [4:0] wr_gray_i;
    logic [4:0] read_i; // binary pointer for read
    logic [4:0] read_gray_i;
    logic [7:0] fifo_mem [0:15];

    // double flopping synchronizers from write -> read
    logic [4:0] sync_read_gray_1;
    logic [4:0] sync_read_gray_2;

    // double flopping synchronizers from read -> write
    logic [4:0] sync_write_gray_1;
    logic [4:0] sync_write_gray_2;

// FIFO WRITE (responsible for full)
    always_ff @(posedge write_clk or posedge write_reset) begin
        if (write_reset) begin
            wr_i <= 5'b0;
            wr_gray_i <= 5'b0;
        end else begin
            if(write_en & ~full) begin
                fifo_mem[wr_i[3:0]] <= data_in;
                wr_i <= wr_i + 1;
                wr_gray_i <= (wr_i + 1) ^ ((wr_i + 1) >> 1); // gray code conversion. Binary ^ Binary >> 1
            end
        end
    end


// FIFO READ (responsible for empty)
    always_ff @(posedge read_clk or posedge read_reset) begin
        if (read_reset) begin
            read_i <= 5'b0;
            read_gray_i <= 5'b0;
            valid <= 0;
        end else begin
            valid <= 0;
            if (read_en & ~empty) begin
                data_out <= fifo_mem[read_i[3:0]];
                read_i <= read_i + 1;
                read_gray_i <= (read_i + 1) ^ ((read_i + 1) >> 1);
                valid <= 1;
        end
    end
    end

// cdc synchronizers from write to read
    always_ff @(posedge write_clk or posedge write_reset) begin
        if(write_reset) begin
            sync_read_gray_1 <= 5'b0;
            sync_read_gray_2 <= 5'b0;
        end else begin  
            sync_read_gray_1 <= read_gray_i;
            sync_read_gray_2 <= sync_read_gray_1;
        end
    end

// cdc synchronizers from read to write
    always_ff @(posedge read_clk or posedge read_reset) begin
        if(read_reset) begin
            sync_write_gray_1 <= 5'b0;
            sync_write_gray_2 <= 5'b0;
        end else begin  
            sync_write_gray_1 <= wr_gray_i;
            sync_write_gray_2 <= sync_write_gray_1;
        end
    end
    
    // for empty, we check if the read pointer is the same as write pointer
    assign empty = (read_gray_i == sync_write_gray_2);

    // to check for full the first top two bits should not be equal (due to gray code conversion) and the data should be equal.
    assign full = (wr_gray_i[4:3] != sync_read_gray_2[4:3]) && (wr_gray_i[2:0] == sync_read_gray_2[2:0]);

endmodule