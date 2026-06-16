module top_mario (
    input wire clk_100mhz,
    input wire reset_n,
    input wire btn_left,
    input wire btn_right,
    input wire btn_jump,
    input wire btn_run,
    input wire uart_rx_pin, // <-- CORRECCIÓN: Entrada física ruteada al pin V18
    output wire tmds_clk_p,
    output wire tmds_clk_n,
    output wire [2:0] tmds_data_p,
    output wire [2:0] tmds_data_n,
    output wire hdmi_txen,
    output wire audio_mclk,
    output wire audio_bclk,
    output wire audio_lrclk,
    output wire audio_dac_sdata,
    inout wire audio_scl,
    inout wire audio_sda,
    output wire [7:0] led
);
    wire pclk, pclk_x5, pclk_x3, locked;
    wire sys_reset = (~reset_n) | (~locked);
    assign hdmi_txen = 1'b1;
    
    // ==========================================
    // RELOJES Y VIDEO BASE
    // ==========================================
    wire clk_12_288m = pclk_x3;
    assign audio_mclk = clk_12_288m;

    clk_wiz_0 clk_inst (
        .clk_in1(clk_100mhz), .clk_out1(pclk), .clk_out2(pclk_x5), .clk_out3(pclk_x3), .locked(locked)
    );
    wire hsync, vsync, video_on;
    wire [9:0] pixel_x, pixel_y;

    vga_sync vga_inst (
        .clk(pclk), .reset(sys_reset), .hsync(hsync), .vsync(vsync), .video_on(video_on), .p_tick(), .pixel_x(pixel_x), .pixel_y(pixel_y)
    );

    // ==========================================
    // RECEPTOR UART Y CRUCE DE RELOJ (CDC)
    // ==========================================
    wire [7:0] raw_uart_data;
    wire uart_dv;
    
    // Instanciación del receptor ejecutándose en el dominio puro de 100MHz
    uart_rx #( .CLKS_PER_BIT(868) ) rx_core (
        .clk(clk_100mhz), .reset(~reset_n), .rx(uart_rx_pin), .data(raw_uart_data), .dv(uart_dv)
    );

    reg [7:0] uart_data_cdc;
    reg uart_toggle_cdc = 1'b0;

    always @(posedge clk_100mhz) begin
        if (uart_dv) begin
            uart_data_cdc   <= raw_uart_data;
            uart_toggle_cdc <= ~uart_toggle_cdc;
        end
    end

    // Sincronizador de 3 etapas en el dominio de pixeles (pclk)
    reg [2:0] sync_toggle_reg = 3'b0;
    always @(posedge pclk) sync_toggle_reg <= {sync_toggle_reg[1:0], uart_toggle_cdc};
    
    wire pclk_uart_ready = sync_toggle_reg[2] ^ sync_toggle_reg[1];

    // Registros de control retenido (pclk domain)
    reg uart_left, uart_right, uart_run, uart_jump;
    reg vsync_prev_top;
    wire top_frame_tick = vsync_prev_top & ~vsync;

    always @(posedge pclk or posedge sys_reset) begin
        if (sys_reset) begin
            uart_left      <= 1'b0;
            uart_right     <= 1'b0;
            uart_run       <= 1'b0;
            uart_jump      <= 1'b0;
            vsync_prev_top <= 1'b0;
        end else begin
            vsync_prev_top <= vsync;

            if (pclk_uart_ready) begin
                case (uart_data_cdc)
                    8'h72: begin uart_right <= 1'b1; uart_left <= 1'b0; end // 'r' (Right)
                    8'h6C: begin uart_left  <= 1'b1; uart_right <= 1'b0; end // 'l' (Left)
                    8'h73: begin uart_left  <= 1'b0; uart_right <= 1'b0; end // 's' (Stop)
                    8'h63: uart_run  <= 1'b1;                                // 'c' (Sprint On)
                    8'h78: uart_run  <= 1'b0;                                // 'x' (Sprint Off)
                    8'h6A: uart_jump <= 1'b1;                                // 'j' (Jump Latch)
                endcase
            end

            // El salto se limpia únicamente tras asegurar su lectura en el cambio de frame
            if (top_frame_tick) begin
                uart_jump <= 1'b0;
            end
        end
    end

    // Mezcla lógica de controles: Teclado MATLAB / Voz + Botones físicos de la Nexys
    wire final_btn_left  = btn_left  | uart_left;
    wire final_btn_right = btn_right | uart_right;
    wire final_btn_jump  = btn_jump  | uart_jump;
    wire final_btn_run   = btn_run   | uart_run;

    // ==========================================
    // SEÑALES DE INTERCONEXIÓN FÍSICA
    // ==========================================
    wire [12:0] mario_x, mush_x;
    wire [8:0]  mario_y, mush_y;
    wire [7:0]  mario_chunk, mush_chunk;
    wire [7:0]  scroll_offset;
    wire        mario_dead, sfx_jump, spawn_mushroom, mush_active;
    wire        on_ground, hit_ceiling, hit_left, hit_right;
    wire        mush_on_ground, mush_hit_L, mush_hit_R;
    wire        is_super, mush_consumed;
    wire [1:0]  mush_state;
    
    wire [7:0] hit_ceil_id, hit_ceil_x;
    wire [3:0] hit_ceil_y;
    wire [7:0] col_chunk_id;
    
    wire       map_we;
    wire [7:0] map_write_x, map_write_id;
    wire [3:0] map_write_y;
    wire [4:0] col_tile_x, col2_tile_x;
    wire [3:0] col_tile_y, col2_tile_y;
    wire       tile_solid_col, tile2_solid_col;

    // ==========================================
    // AUDIO DIGITAL (DSP)
    // ==========================================
    wire audio_init_done, next_audio_sample;
    wire [15:0] rom_data_jump, rom_data_coin, addr_jump, addr_coin, pcm_mixed;
    
    wire sfx_death, sfx_win, sfx_powerup;
    wire [15:0] rom_data_death;
    wire [15:0] rom_data_win;
    wire [15:0] rom_data_powerup;
    wire [16:0] addr_death;
    wire [16:0] addr_win;
    wire [16:0] addr_powerup;

    audio_config_init audio_init (
        .clk(pclk), .reset(sys_reset), .scl(audio_scl), .sda(audio_sda), .done(audio_init_done)
    );
    blk_mem_gen_salto rom_salto_inst (.clka(clk_12_288m), .addra(addr_jump), .douta(rom_data_jump));
    blk_mem_gen_moneda rom_moneda_inst (.clka(clk_12_288m), .addra(addr_coin), .douta(rom_data_coin));
    blk_mem_gen_muerte rom_muerte_inst (.clka(clk_12_288m), .addra(addr_death), .douta(rom_data_death));
    blk_mem_gen_win rom_win_inst (.clka(clk_12_288m), .addra(addr_win), .douta(rom_data_win));
    blk_mem_gen_powerup rom_powerup_inst (.clka(clk_12_288m), .addra(addr_powerup), .douta(rom_data_powerup));
    audio_controller dsp_mixer (
        .clk_12m(clk_12_288m), .reset(sys_reset),
        .btn_jump(sfx_jump), .btn_coin(spawn_mushroom), .btn_death(sfx_death), .btn_win(sfx_win),
        .next_sample(next_audio_sample), 
        .addr_jump(addr_jump), .addr_coin(addr_coin), .addr_death(addr_death), .addr_win(addr_win),
        .data_jump(rom_data_jump), .data_coin(rom_data_coin), .data_death(rom_data_death), .data_win(rom_data_win),
        .audio_out(pcm_mixed), .btn_powerup(sfx_powerup), .addr_powerup(addr_powerup), .data_powerup(rom_data_powerup)
    );
    i2s_master tx_i2s (
        .clk_12m(clk_12_288m), .reset(sys_reset), .audio_in(audio_init_done ? pcm_mixed : 16'd0),
        .bclk(audio_bclk), .lrclk(audio_lrclk), .sdata(audio_dac_sdata), .next_sample(next_audio_sample)
    );

    // ==========================================
    // MOTORES DE LÓGICA Y ESTADO
    // ==========================================
    mario_fsm fsm_inst(
        .clk(pclk), .reset(sys_reset), .vsync(vsync),
        .btn_right(final_btn_right), .btn_left(final_btn_left), .btn_jump(final_btn_jump), .btn_run(final_btn_run),
        .on_ground(on_ground), .hit_ceiling(hit_ceiling), .hit_left(hit_left), .hit_right_col(hit_right),
        .hit_ceil_id(hit_ceil_id), .hit_ceil_x(hit_ceil_x), .hit_ceil_y(hit_ceil_y),
        .mush_active(mush_active), .mush_x(mush_x), .mush_y(mush_y), .mush_state(mush_state),
        .mush_consumed(mush_consumed), .is_super(is_super),
        .map_we(map_we), .map_write_x(map_write_x), .map_write_y(map_write_y), .map_write_id(map_write_id),
        .spawn_mushroom(spawn_mushroom), .mario_x(mario_x), .mario_y(mario_y), .mario_chunk(mario_chunk),
        .scroll_offset(scroll_offset), .mario_dead(mario_dead), .sfx_jump(sfx_jump),
        .sfx_death(sfx_death), .sfx_win(sfx_win), .sfx_powerup(sfx_powerup)
    );

    mushroom_fsm mush_inst(
        .clk(pclk), .reset(sys_reset), .vsync(vsync),
        .spawn_trigger(spawn_mushroom), .spawn_tile_x(map_write_x), .spawn_tile_y(map_write_y),
        .on_ground(mush_on_ground), .hit_left(mush_hit_L), .hit_right(mush_hit_R),
        .consumed(mush_consumed), .mush_state_out(mush_state),
        .mush_x(mush_x), .mush_y(mush_y), .mush_active(mush_active), .mush_chunk(mush_chunk)
    );

    motor_colisiones cols_inst(
        .clk(pclk), .mario_x(mario_x), .mario_y(mario_y), .scroll_offset(scroll_offset),
        .col_tile_x(col_tile_x), .col_tile_y(col_tile_y), .tile_solid(tile_solid_col), .tile_chunk_id(col_chunk_id),
        .hit_ceil_id(hit_ceil_id), .hit_ceil_x(hit_ceil_x), .hit_ceil_y(hit_ceil_y),
        .is_super(is_super),
        .on_ground(on_ground), .hit_ceiling(hit_ceiling), .hit_left(hit_left), .hit_right(hit_right)
    );
    
    wire [7:0] dummy_id, dummy_cx;
    wire [3:0] dummy_cy;
    wire dummy_ceil;
    motor_colisiones mush_cols(
        .clk(pclk), .mario_x(mush_x), .mario_y(mush_y), .scroll_offset(scroll_offset),
        .col_tile_x(col2_tile_x), .col_tile_y(col2_tile_y), .tile_solid(tile2_solid_col), .tile_chunk_id(8'd0),
        .hit_ceil_id(dummy_id), .hit_ceil_x(dummy_cx), .hit_ceil_y(dummy_cy),
        .on_ground(mush_on_ground), .hit_ceiling(dummy_ceil), .hit_left(mush_hit_L), .hit_right(mush_hit_R)
    );
    wire [7:0] bg_chunk_id;
    wire bg_is_solid; 
    ram_escenario map_inst(
        .clk(pclk), .screen_tile_x(pixel_x[9:5]), .screen_tile_y(pixel_y[8:5]), .scroll_offset(scroll_offset), 
        .chunk_id(bg_chunk_id), .is_solid(bg_is_solid), 
        .col_tile_x(col_tile_x), .col_tile_y(col_tile_y), .col_is_solid(tile_solid_col), .col_chunk_id(col_chunk_id),
        .col2_tile_x(col2_tile_x), .col2_tile_y(col2_tile_y), .col2_is_solid(tile2_solid_col),
        .write_en(map_we), .write_abs_x(map_write_x), .write_y(map_write_y), .write_id(map_write_id)
    );

    // ==========================================
    // PIPELINE DE RENDERIZADO Y LATENCIA (Z-INDEX)
    // ==========================================
    reg [2:0] video_on_delay, hsync_delay, vsync_delay;
    reg [4:0] bg_px_c1, bg_py_c1, mario_px_c1, mario_py_c1, mush_px_c1, mush_py_c1;
    reg is_mario_c1, is_mario_c2, is_mush_c1, is_mush_c2;
    wire [12:0] pixel_abs_x_c0 = {scroll_offset, 5'b0} + pixel_x;
    wire [6:0]  m_h = is_super ? 7'd64 : 7'd32;
    wire is_mario_c0 = (pixel_abs_x_c0 >= mario_x && pixel_abs_x_c0 < mario_x + 32 && pixel_y >= mario_y && pixel_y < mario_y + m_h);
    wire is_mush_c0  = mush_active && (pixel_abs_x_c0 >= mush_x && pixel_abs_x_c0 < mush_x + 32 && pixel_y >= mush_y && pixel_y < mush_y + 32);
    wire [5:0] mario_y_offset = pixel_y[5:0] - mario_y[5:0];
    
    always @(posedge pclk) begin
        hsync_delay    <= {hsync_delay[1:0], hsync};
        vsync_delay    <= {vsync_delay[1:0], vsync};
        video_on_delay <= {video_on_delay[1:0], video_on};

        bg_px_c1 <= pixel_x[4:0]; bg_py_c1 <= pixel_y[4:0];
        mario_px_c1 <= pixel_abs_x_c0[4:0] - mario_x[4:0]; mario_py_c1 <= mario_y_offset[4:0];
        mush_px_c1  <= pixel_abs_x_c0[4:0] - mush_x[4:0];
        mush_py_c1  <= pixel_y[4:0] - mush_y[4:0];
        
        is_mario_c1 <= is_mario_c0; is_mario_c2 <= is_mario_c1;
        is_mush_c1  <= is_mush_c0;  is_mush_c2  <= is_mush_c1;
    end
    
    wire [7:0] final_mario_chunk = (is_super && mario_y_offset >= 6'd32) ? mario_chunk + 1'b1 : mario_chunk;
    wire [3:0] bg_color_idx, mario_color_idx, mush_color_idx;
    rom_chunks_mario rom_bg(.clk(pclk), .chunk_id(bg_chunk_id), .pixel_x(bg_px_c1), .pixel_y(bg_py_c1), .pixel_data(bg_color_idx));
    rom_chunks_mario rom_mario(.clk(pclk), .chunk_id(final_mario_chunk), .pixel_x(mario_px_c1), .pixel_y(mario_py_c1), .pixel_data(mario_color_idx));
    rom_chunks_mario rom_mush(.clk(pclk), .chunk_id(mush_chunk), .pixel_x(mush_px_c1), .pixel_y(mush_py_c1), .pixel_data(mush_color_idx));
    
    wire [3:0] final_color_idx = (is_mush_c2 && mush_color_idx != 4'h0) ? mush_color_idx :
                                 (is_mario_c2 && mario_color_idx != 4'h0) ? mario_color_idx : bg_color_idx;
                                 
    wire [23:0] raw_rgb_24;
    paleta_rgb palette(.color_index(final_color_idx), .rgb_24(raw_rgb_24));

    // ==========================================
    // SALIDA FÍSICA HDMI
    // ==========================================
    rgb2dvi_0 hdmi_tx (
        .TMDS_Clk_p(tmds_clk_p), .TMDS_Clk_n(tmds_clk_n),
        .TMDS_Data_p(tmds_data_p), .TMDS_Data_n(tmds_data_n),
        .aRst(sys_reset),
        .vid_pData(video_on_delay[2] ? {raw_rgb_24[23:16], raw_rgb_24[7:0], raw_rgb_24[15:8]} : 24'h000000),
        .vid_pVDE(video_on_delay[2]), .vid_pHSync(hsync_delay[2]), .vid_pVSync(vsync_delay[2]),
        .PixelClk(pclk), .SerialClk(pclk_x5)
    );
    
    // ==========================================
    // ASIGNACIÓN DE LEDS PARA DIAGNÓSTICO RETENIDO
    // ==========================================
    assign led[0] = uart_right;      // Se enciende al presionar D (o comando 'right')
    assign led[1] = uart_left;       // Se enciende al presionar A (o comando 'left')
    assign led[2] = uart_jump;       // Destella un instante al presionar Espacio (o 'up')
    assign led[3] = uart_run;        // Se enciende al presionar Shift
    assign led[4] = pclk_uart_ready; // Destello imperceptible (indica pulso de datos válido)
    assign led[5] = uart_toggle_cdc; // Conmutará de estado (ON/OFF) cada que reciba CUALQUIER byte
    assign led[6] = sys_reset;       // SI ESTÁ ENCENDIDO, TU PLACA ESTÁ BLOQUEADA EN RESET
    assign led[7] = locked;          // Debe estar encendido fijo (indica que el reloj de video es estable)
endmodule