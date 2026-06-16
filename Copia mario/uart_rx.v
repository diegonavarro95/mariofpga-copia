module uart_rx #(parameter CLKS_PER_BIT = 868) (
    input clk, input reset, input rx, output reg [7:0] data, output reg dv
);
    reg rx_1, rx_2;
    reg [2:0] state, bit_idx;
    reg [15:0] clk_cnt;

    always @(posedge clk) {rx_2, rx_1} <= {rx_1, rx};

    always @(posedge clk or posedge reset) begin
        if (reset) begin state <= 0; dv <= 0; end
        else begin
            dv <= 0;
            case (state)
                0: if (!rx_2) begin state <= 1; clk_cnt <= CLKS_PER_BIT/2; end
                1: if (clk_cnt == 0) begin
                       if (!rx_2) begin state <= 2; clk_cnt <= CLKS_PER_BIT; bit_idx <= 0; end
                       else state <= 0;
                   end else clk_cnt <= clk_cnt - 1;
                2: if (clk_cnt == 0) begin
                       data[bit_idx] <= rx_2; clk_cnt <= CLKS_PER_BIT;
                       if (bit_idx == 7) state <= 3; else bit_idx <= bit_idx + 1;
                   end else clk_cnt <= clk_cnt - 1;
                3: if (clk_cnt == 0) begin dv <= 1; state <= 0; end else clk_cnt <= clk_cnt - 1;
                default: state <= 0;
            endcase
        end
    end
endmodule