module async_fifo(
    input wire write_clk,
    input wire write_reset,
    input wire write_en,
    input wire read_clk,
    input wire read_en,
    input wire read_reset,
    input wire [7:0] data_in,

    output reg [7:0] data_out,
    output wire full,
    output wire empty,
    output reg valid
);

    reg [4:0] wr_i; // binary pointer
    reg [4:0] wr_gray_i; // gray code converted write pointer
    reg [4:0] read_i; // read pointer
    reg [4:0] read_gray_i; // gray code converted read pointer
    reg [7:0] fifo_mem [0:15];

    // read and write syncrhonizers 
    reg [4:0] sync_read_gray_1;
    reg [4:0] sync_read_gray_2;
    reg [4:0] sync_write_gray_1;
    reg [4:0] sync_write_gray_2;

    // FIFO WRITE (responsible for full)
    always @(posedge write_clk or posedge write_reset) begin
        if (write_reset) begin
            wr_i <= 5'b0;
            wr_gray_i <= 5'b0;
        end else begin
            if(write_en & ~full) begin
                fifo_mem[wr_i[3:0]] <= data_in;
                wr_i <= wr_i + 1;
                wr_gray_i <= (wr_i + 1) ^ ((wr_i + 1) >> 1);
            end
        end
    end

    // FIFO READ (responsible for empty)
    always @(posedge read_clk or posedge read_reset) begin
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
    always @(posedge write_clk or posedge write_reset) begin
        if(write_reset) begin
            sync_read_gray_1 <= 5'b0;
            sync_read_gray_2 <= 5'b0;
        end else begin
            sync_read_gray_1 <= read_gray_i;
            sync_read_gray_2 <= sync_read_gray_1;
        end
    end

    // cdc synchronizers from read to write
    always @(posedge read_clk or posedge read_reset) begin
        if(read_reset) begin
            sync_write_gray_1 <= 5'b0;
            sync_write_gray_2 <= 5'b0;
        end else begin
            sync_write_gray_1 <= wr_gray_i;
            sync_write_gray_2 <= sync_write_gray_1;
        end
    end

    // empty when the read pointer and write pointer points to the same.
    assign empty = (read_gray_i == sync_write_gray_2);
    // due to wrapping and gray code conversion, the first two bits need to not be equal and then the data (last 3 bits) need to be equal
    assign full = (wr_gray_i[4:3] != sync_read_gray_2[4:3]) && (wr_gray_i[2:0] == sync_read_gray_2[2:0]);

endmodule
