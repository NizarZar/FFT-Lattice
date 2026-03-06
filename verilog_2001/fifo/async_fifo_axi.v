module async_fifo_axi(
    // write (slave / incoming stream)
    input wire s_axis_aclk,
    input wire s_axis_aresetn, // active low
    input wire s_axis_tvalid, // slave is listening from master if there is valid data
    input wire [7:0] s_axis_tdata,
    output wire s_axis_tready, // ready to receive data (sent to master) (slave can assert and deassert)

    // read (master / outgoing stream)
    input wire m_axis_aclk,
    input wire m_axis_aresetn,
    input wire m_axis_tready, // master receives that slave is ready.
    output wire [7:0] m_axis_tdata,
    output wire m_axis_tvalid // master: i have valid data waiting (keep high until slave asserts ready)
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

    // binary conversions of synchronized pointers (for proper full/empty detection)
    reg [4:0] sync_read_bin;
    reg [4:0] sync_write_bin;

    // gray to binary conversion function
    function [4:0] gray2bin;
        input [4:0] gray;
        begin
            gray2bin[4] = gray[4];
            gray2bin[3] = gray[4] ^ gray[3];
            gray2bin[2] = gray2bin[3] ^ gray[2];
            gray2bin[1] = gray2bin[2] ^ gray[1];
            gray2bin[0] = gray2bin[1] ^ gray[0];
        end
    endfunction

    // write
    always @(posedge s_axis_aclk or negedge s_axis_aresetn) begin
        if(!s_axis_aresetn) begin
            wr_i <= 5'b0;
            wr_gray_i <= 5'b0;
        end else begin
            if(s_axis_tvalid & s_axis_tready) begin
                fifo_mem[wr_i[3:0]] <= s_axis_tdata;
                wr_i <= wr_i + 1;
                wr_gray_i <= (wr_i + 1) ^ ((wr_i + 1) >> 1);
            end
        end
    end

    // read — only advance the pointer on a completed handshake
    // m_axis_tdata is combinational (below), so no need to latch it here
    always @(posedge m_axis_aclk or negedge m_axis_aresetn) begin
        if(!m_axis_aresetn) begin
            read_i <= 5'b0;
            read_gray_i <= 5'b0;
        end else begin
            if(m_axis_tready && m_axis_tvalid) begin
                read_i <= read_i + 1;
                read_gray_i <= (read_i + 1) ^ ((read_i + 1) >> 1);
            end
        end
    end

    // combinational output: data is always present at read_i when tvalid is high
    // this satisfies the AXI-Stream requirement that tdata is stable whenever tvalid is asserted
    assign m_axis_tdata = fifo_mem[read_i[3:0]];

    // CDC: read pointer into write clock domain
    always @(posedge s_axis_aclk or negedge s_axis_aresetn) begin
        if(!s_axis_aresetn) begin
            sync_read_gray_1 <= 5'b0;
            sync_read_gray_2 <= 5'b0;
            sync_read_bin <= 5'b0;
        end else begin
            sync_read_gray_1 <= read_gray_i;
            sync_read_gray_2 <= sync_read_gray_1;
            sync_read_bin <= gray2bin(sync_read_gray_2);
        end
    end

    // CDC: write pointer into read clock domain
    always @(posedge m_axis_aclk or negedge m_axis_aresetn) begin
        if(!m_axis_aresetn) begin
            sync_write_gray_1 <= 5'b0;
            sync_write_gray_2 <= 5'b0;
            sync_write_bin <= 5'b0;
        end else begin
            sync_write_gray_1 <= wr_gray_i;
            sync_write_gray_2 <= sync_write_gray_1;
            sync_write_bin <= gray2bin(sync_write_gray_2);
        end
    end

    // check if full
    wire full;
    assign full = ((wr_i[4] != sync_read_bin[4]) &&
                   (wr_i[3:0] == sync_read_bin[3:0]));

    // check if empty
    reg empty_r;
    wire empty_next;
    assign empty_next = (read_i == sync_write_bin);

    always @(posedge m_axis_aclk or negedge m_axis_aresetn) begin
        if(!m_axis_aresetn)
            empty_r <= 1'b1;
        else
            empty_r <= empty_next;
    end

    // not full = slave is ready to accept | not empty = master has valid data
    assign s_axis_tready = !full;
    assign m_axis_tvalid = !empty_r;

endmodule