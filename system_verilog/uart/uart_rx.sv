module uart_rx #(
    parameter CLOCK_FREQ = 25000000,
    parameter BAUD_RATE = 115200
)(
    input wire clk,
    input wire reset,
    input wire rx_line,
    output logic [7:0] rx_data,
    output logic rx_done
);

    typedef enum logic [2:0] {
        IDLE,
        START,
        DATA,
        STOP,
        DONE
    } state_t;

    localparam integer BAUD_TICK_COUNT = CLOCK_FREQ / BAUD_RATE;

    state_t state = IDLE;
    logic [12:0] baud_counter = 0;
    logic [2:0] bit_index = 0;
    logic [7:0] rx_shift = 0;

    // sync the data to prevent metastability
    logic rx_sync1, rx_sync2;
    always_ff @(posedge clk) begin
        rx_sync1 <= rx_line;
        rx_sync2 <= rx_sync1;
    end

    always_ff @(posedge clk or posedge reset) begin
        if(reset) begin
            state        <= IDLE;
            rx_done      <= 0;
            baud_counter <= 0;
            rx_data      <= 8'b0;
        end else begin
            rx_done <= 0;
            case(state)
                IDLE: begin
                    if(rx_sync2 == 0) begin
                        state        <= START;
                        baud_counter <= 0;
                    end
                end
                START: begin
                    if (baud_counter == (BAUD_TICK_COUNT/2)) begin
                        state        <= DATA;
                        baud_counter <= 0;
                        bit_index    <= 0;
                    end else
                        baud_counter <= baud_counter + 1;
                end
                DATA: begin
                    if(baud_counter == BAUD_TICK_COUNT - 1) begin
                        baud_counter        <= 0;
                        rx_shift[bit_index] <= rx_sync2;
                        if(bit_index == 7)
                            state     <= STOP;
                        else
                            bit_index <= bit_index + 1;
                    end else
                        baud_counter <= baud_counter + 1;
                end
                STOP: begin
                    if(baud_counter == BAUD_TICK_COUNT-1) begin
                        state        <= DONE;
                        baud_counter <= 0;
                    end else
                        baud_counter <= baud_counter + 1;
                end
                DONE: begin
                    rx_data <= rx_shift;
                    rx_done <= 1;
                    state   <= IDLE;
                end
            endcase
        end
    end
endmodule