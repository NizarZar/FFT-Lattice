module fir_filter_axi(
    input wire clk,
    input wire resetn,

    // write into FIR
    input wire [7:0] s_axis_tdata,
    input wire s_axis_tvalid,
    output wire s_axis_tready,

    // read from FIFO
    input wire m_axis_tready,
    output wire [15:0] m_axis_tdata,
    output reg m_axis_tvalid
);

    reg [7:0] stored_data [0:2];

    localparam signed [7:0] COEFF_0 = 8'sd2;
    localparam signed [7:0] COEFF_1 = 8'sd3;
    localparam signed [7:0] COEFF_2 = 8'sd2;


    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            stored_data[0] <= 8'b0;
            stored_data[1] <= 8'b0;
            stored_data[2] <= 8'b0;
            m_axis_tvalid <= 0;
        end else begin
            if (s_axis_tvalid & s_axis_tready) begin
                m_axis_tvalid <= 1;
                stored_data[0] <= s_axis_tdata;
                stored_data[1] <= stored_data[0];
                stored_data[2] <= stored_data[1];
            end
        end
    end

    assign m_axis_tdata = (COEFF_0 * s_axis_tdata) + (COEFF_1 * stored_data[0]) + (COEFF_2 * stored_data[1]);

endmodule
