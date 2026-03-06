module fft_engine (
    input wire clk,
    input wire reset,
    input wire [15:0] fir_data_in,
    input wire fir_valid,

    output wire ready, // when fft is ready for new data
    output wire done, // high for one cycle when transform is complete

    output reg [15:0] fft_mag_out, // magnitude
    output reg [$clog2(5):0] fft_bin_idx, // frequency bin
    output reg fft_valid
);



endmodule