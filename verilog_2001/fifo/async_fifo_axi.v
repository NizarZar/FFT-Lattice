module async_fifo_axi(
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






endmodule