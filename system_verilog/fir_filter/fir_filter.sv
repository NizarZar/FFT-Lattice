module fir_filter(
    input wire clk,
    input wire reset,
    input wire [7:0] fifo_data,
    input wire fifo_valid,
    output logic [15:0] fir_data_out,
    output logic fir_valid
);

    logic [7:0] stored_data [0:2];
    logic signed [7:0] coefficients [0:2];
    localparam taps = 3;

    // coefficients
    localparam signed [7:0] COEFF_0 = 8'sd2;
    localparam signed [7:0] COEFF_1 = 8'sd3;
    localparam signed [7:0] COEFF_2 = 8'sd2;

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            for (integer i = 0; i < taps; i = i + 1)
                stored_data[i] <= 8'b0;
            fir_valid <= 0;
            fir_data_out <= 0;
        end else begin
            fir_valid <= fifo_valid;
            if (fifo_valid) begin
                fir_data_out <= (COEFF_0 * fifo_data) + (COEFF_1 * stored_data[0]) + (COEFF_2 * stored_data[1]);
                stored_data[0] <= fifo_data;
                stored_data[1] <= stored_data[0];
                stored_data[2] <= stored_data[1];
        end
        end
    end

endmodule