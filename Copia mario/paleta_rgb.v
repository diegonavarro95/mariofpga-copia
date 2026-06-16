module paleta_rgb (
    input  wire [3:0] color_index,
    output reg  [23:0] rgb_24
);
    always @(*) begin
        case (color_index)
            4'h0: rgb_24 = 24'h5C94FC;
            4'h1: rgb_24 = 24'h000000;
            4'h2: rgb_24 = 24'hBCBCBC;
            4'h3: rgb_24 = 24'h008800;
            4'h4: rgb_24 = 24'h00D800;
            4'h5: rgb_24 = 24'h7C4C00;
            4'h6: rgb_24 = 24'hC49C00;
            4'h7: rgb_24 = 24'hFCA044;
            4'h8: rgb_24 = 24'h444444;
            4'h9: rgb_24 = 24'h7C5800;
            4'hA: rgb_24 = 24'h00A8E4;
            4'hB: rgb_24 = 24'hE87000;
            4'hC: rgb_24 = 24'hE40058;
            4'hD: rgb_24 = 24'hF878F8;
            4'hE: rgb_24 = 24'hFCE840;
            4'hF: rgb_24 = 24'hFCFCFC;
            default: rgb_24 = 24'h000000;
        endcase
    end
endmodule