module top (
    input wire i_Clk,
    input wire i_Switch_1,
    input wire i_UART_RX,
    input wire i_Switch_2, // fifo1 write reset
    output wire o_UART_TX,
    output logic o_LED_1,
    output logic o_LED_2,
    output logic o_LED_3,
    output logic o_LED_4
);

    // generating 48 kHZ clock for FIR
    logic [9:0] clk_counter = 0;
    logic fir_clk_reg = 0;
    wire fir_clk;

    always_ff @(posedge i_Clk) begin
        if (clk_counter == 10'd260) begin
            clk_counter <= 0;
            fir_clk_reg <= ~fir_clk_reg;
        end else begin
            clk_counter <= clk_counter + 1;
        end
    end

    `ifdef SYNTHESIS
    SB_GB clk_buf(
        .USER_SIGNAL_TO_GLOBAL_BUFFER(fir_clk_reg),
        .GLOBAL_BUFFER_OUTPUT(fir_clk)
    );
    `else
        assign fir_clk = fir_clk_reg;
    `endif

    // resets
    wire reset = i_Switch_1;
    wire write_reset_fifo1 = i_Switch_2;

    // uart rx
    wire [7:0] rx_data;
    wire rx_done;

      uart_rx #(
        .CLOCK_FREQ(25_000_000),
        .BAUD_RATE(115200)
    ) RX0 (
        .clk     (i_Clk),
        .reset   (reset),
        .rx_line (i_UART_RX), //input
        .rx_data (rx_data),
        .rx_done (rx_done)
    );

    // FIFO 1 - UART RX -> FIR
    wire [7:0] fifo1_data_out;
    wire fifo1_empty;
    wire fifo1_full;
    wire fifo1_valid;

    async_fifo FIFO1 (
        .write_clk (i_Clk),
        .write_reset (write_reset_fifo1),
        .write_en (rx_done),
        .data_in (rx_data),

        .read_clk (fir_clk),
        .read_reset (reset),
        .read_en (~fifo1_empty),
        .data_out (fifo1_data_out),
        .empty (fifo1_empty),
        .full (fifo1_full),
        .valid (fifo1_valid)
    );

    // domain crossing to FIR clk
    // FIR
    wire [15:0] fir_data_out;
    wire fir_valid;

    fir_filter FIR0 (
        .clk (fir_clk),
        .reset (reset),
        .fifo_data (fifo1_data_out),
        .fifo_valid (fifo1_valid),
        .fir_data_out (fir_data_out),
        .fir_valid (fir_valid)
    );

    // FIFO 2 from FIR -> UART tx

    logic send_high_byte = 0;
    logic [7:0] fifo2_write_data;
    logic fifo2_write_en;
    logic [7:0] high_byte_hold = 0;

    always_ff @(posedge fir_clk or posedge reset) begin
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
        .write_clk (fir_clk),
        .write_reset (reset),
        .write_en (fifo2_write_en),
        .data_in (fifo2_write_data),

        .read_clk (i_Clk),
        .read_reset (reset),
        .read_en (~fifo2_empty & ~tx_busy),
        .data_out (fifo2_data_out),
        .empty (fifo2_empty),
        .full (fifo2_full),
        .valid (fifo2_valid)
    );

    // UART TX FIFO -> PC

    uart_tx #(
        .CLOCK_FREQ(25_000_000),
        .BAUD_RATE(115200)
    ) TX0 (
        .clk      (i_Clk),
        .reset    (reset),
        .tx_data  (fifo2_data_out), // fifo output
        .tx_start (fifo2_valid), // ready signal
        .tx_line  (o_UART_TX), //output
        .tx_busy  (tx_busy)
    );

    // LEDS: led 1 blinks when uart rx receives data, led 2 when fifo1 is full, led3 when fifo2 is full, led4 uart tx busy
    logic [23:0] blink_counter = 0;
    always_ff @(posedge i_Clk or posedge reset) begin
        if (reset)
            blink_counter <= 0;
        else if (rx_done)
            blink_counter <= 24'd12_500_000; // ~0.5s visible blink
        else if (blink_counter != 0)
            blink_counter <= blink_counter - 1;
    end

    always_ff @(posedge i_Clk) begin
        o_LED_1 <= (blink_counter != 0);
        o_LED_2 <= fifo1_full;
        o_LED_3 <= fifo2_full;
        o_LED_4 <= tx_busy;
    end

endmodule