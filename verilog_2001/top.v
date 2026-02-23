module top (
    input wire i_Clk,
    input wire i_Switch_1,
    input wire i_UART_RX,
    input wire i_Switch_2,
    output wire o_UART_TX,
    output reg o_LED_1,
    output reg o_LED_2,
    output reg o_LED_3,
    output reg o_LED_4
);

    reg [9:0] clk_counter;
    reg fir_clk_reg;
    wire fir_clk;

    always @(posedge i_Clk or posedge reset) begin
        if (reset) begin
            clk_counter <= 10'd0;
            fir_clk_reg <= 1'b0;
        end else if (clk_counter == 10'd260) begin
            clk_counter <= 10'd0;
            fir_clk_reg <= ~fir_clk_reg;
        end else begin
            clk_counter <= clk_counter + 1;
        end
    end

    //assign fir_clk = fir_clk_reg;
    SB_GB clk_buf(
        .USER_SIGNAL_TO_GLOBAL_BUFFER(fir_clk_reg),
        .GLOBAL_BUFFER_OUTPUT(fir_clk)
    );
    wire reset = i_Switch_1;
    wire write_reset_fifo1 = i_Switch_2;

    // uart rx
    wire [7:0] rx_data;
    wire rx_done;

    uart_rx #(
        .CLOCK_FREQ(25000000),
        .BAUD_RATE(115200)
    ) RX0 (
        .clk(i_Clk),
        .reset(reset),
        .rx_line(i_UART_RX),
        .rx_data(rx_data),
        .rx_done(rx_done)
    );

    // FIFO 1 - UART RX -> FIR
    wire [7:0] fifo1_data_out;
    wire fifo1_empty;
    wire fifo1_full;
    wire fifo1_valid;

    async_fifo FIFO1 (
        .write_clk(i_Clk),
        .write_reset(write_reset_fifo1),
        .write_en(rx_done),
        .data_in(rx_data),
        .read_clk(fir_clk),
        .read_reset(reset),
        .read_en(~fifo1_empty),
        .data_out(fifo1_data_out),
        .empty(fifo1_empty),
        .full(fifo1_full),
        .valid(fifo1_valid)
    );

    // FIR
    wire [15:0] fir_data_out;
    wire fir_valid;

    fir_filter FIR0 (
        .clk(fir_clk),
        .reset(reset),
        .fifo_data(fifo1_data_out),
        .fifo_valid(fifo1_valid),
        .fir_data_out(fir_data_out),
        .fir_valid(fir_valid)
    );

    // FIFO 2 from FIR -> UART tx
    reg send_high_byte;
    reg [7:0] fifo2_write_data;
    reg fifo2_write_en;
    reg [7:0] high_byte_hold;

    always @(posedge fir_clk or posedge reset) begin
        if(reset) begin
            send_high_byte <= 0;
            fifo2_write_en <= 0;
            fifo2_write_data <= 0;
            high_byte_hold <= 0;
        end else begin
            fifo2_write_en <= 0;
            if(fir_valid && !send_high_byte) begin
                fifo2_write_data <= fir_data_out[7:0];
                fifo2_write_en <= 1;
                high_byte_hold <= fir_data_out[15:8];
                send_high_byte <= 1;
            end else if (send_high_byte) begin
                fifo2_write_data <= high_byte_hold;
                fifo2_write_en <= 1;
                send_high_byte <= 0;
            end
        end
    end

    wire [7:0] fifo2_data_out;
    wire fifo2_empty;
    wire fifo2_full;
    wire fifo2_valid;
    wire tx_busy;

    async_fifo FIFO2(
        .write_clk(fir_clk),
        .write_reset(reset),
        .write_en(fifo2_write_en),
        .data_in(fifo2_write_data),
        .read_clk(i_Clk),
        .read_reset(reset),
        .read_en(~fifo2_empty & ~tx_busy),
        .data_out(fifo2_data_out),
        .empty(fifo2_empty),
        .full(fifo2_full),
        .valid(fifo2_valid)
    );

    // UART TX FIFO -> PC
    uart_tx #(
        .CLOCK_FREQ(25000000),
        .BAUD_RATE(115200)
    ) TX0 (
        .clk(i_Clk),
        .reset(reset),
        .tx_data(fifo2_data_out),
        .tx_start(fifo2_valid),
        .tx_line(o_UART_TX),
        .tx_busy(tx_busy)
    );

    // LEDS
    reg [23:0] blink_counter;
    always @(posedge i_Clk or posedge reset) begin
        if (reset)
            blink_counter <= 0;
        else if (rx_done)
            blink_counter <= 24'd12_500_000;
        else if (blink_counter != 0)
            blink_counter <= blink_counter - 1;
    end

    always @(posedge i_Clk) begin
        o_LED_1 <= (blink_counter != 0);
        o_LED_2 <= fifo1_full;
        o_LED_3 <= fifo2_full;
        o_LED_4 <= tx_busy;
    end

endmodule
