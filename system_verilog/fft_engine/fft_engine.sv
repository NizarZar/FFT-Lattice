module fft_engine (
    input wire clk,
    input wire reset,
    input wire [15:0] fir_data_in,
    input wire fir_valid,

    output logic ready, // when fft is ready for new data
    output logic done, // high for one cycle when transform is complete

    output logic [15:0] fft_mag_out, // magnitude
    output logic [5:0] fft_bin_idx, // frequency bin
    output logic fft_valid
);



endmodule