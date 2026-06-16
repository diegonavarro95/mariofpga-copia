module rom_chunks_mario (
    input wire clk,
    input wire [7:0] chunk_id,
    input wire [4:0] pixel_x,
    input wire [4:0] pixel_y,
    output wire [3:0] pixel_data
);

    // Concatenación para aplanar la dirección 3D a 1D
    wire [17:0] flat_address = {chunk_id, pixel_y, pixel_x};

    // Instancia de la IP generada por Vivado (Block Memory Generator)
    // Asegúrate de que el nombre del módulo coincida con el que le diste a la IP
    blk_mem_gen_HDMI ip_bram_inst (
        .clka(clk),
        .addra(flat_address),
        .douta(pixel_data)
    );

endmodule