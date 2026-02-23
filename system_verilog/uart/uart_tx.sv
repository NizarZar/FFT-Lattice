module uart_tx #(
    parameter CLOCK_FREQ = 25000000,
    parameter BAUD_RATE = 115200
) (
    input wire clk,
    input wire reset,
    input wire [7:0] tx_data,
    input wire tx_start,
    output logic tx_line,
    output logic tx_busy
);

    typedef enum logic [1:0]
    {
        IDLE,
        DATA
    } state_t;

    localparam integer BAUD_TICK_COUNT = CLOCK_FREQ / BAUD_RATE;
    state_t state = IDLE;

    logic[9:0] shift_reg;
    logic[12:0] baud_counter = 0;
    logic[3:0] bit_index = 0;

    always_ff @(posedge clk or posedge reset) begin
        if(reset) begin
            state <= IDLE;
            tx_line <= 1'b1;
            tx_busy <= 0;
            baud_counter <= 0;
            bit_index <= 0;
        end else begin
            case (state)
                IDLE: begin
                    tx_line <= 1'b1;
                    tx_busy <= 0;
                    if(tx_start) begin
                        shift_reg <= {1'b1, tx_data, 1'b0};
                        state <= DATA;
                        tx_busy <= 1;
                        baud_counter <= 0;
                        bit_index <= 0;
                    end
                end
                DATA: begin
                    tx_line <= shift_reg[0];
                    if(baud_counter < BAUD_TICK_COUNT - 1)
                        baud_counter <= baud_counter + 1;
                    else begin
                        baud_counter <= 0;
                        shift_reg <= {1'b1, shift_reg[9:1]};
                        bit_index <= bit_index + 1;
                        if(bit_index == 9)
                            state <= IDLE;
                    end
                end
            endcase
        end
    end
endmodule