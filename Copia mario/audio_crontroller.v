module audio_controller (
    input wire clk_12m,
    input wire reset,
    input wire btn_jump,
    input wire btn_coin,
    input wire btn_death,
    input wire btn_win,
    input wire next_sample,
    input wire btn_powerup,
    
    output reg [15:0] addr_jump,
    output reg [15:0] addr_coin,
    output reg [16:0] addr_death,
    output reg [16:0] addr_win,
    output reg [16:0] addr_powerup,
    
    
    input wire [15:0] data_jump,
    input wire [15:0] data_coin,
    input wire [15:0] data_death,
    input wire [15:0] data_win,
    input wire [15:0] data_powerup,
    
    output wire [15:0] audio_out
);
    parameter MAX_JUMP = 14438;
    parameter MAX_COIN = 12496;
    parameter MAX_DEATH = 75000; 
    parameter MAX_WIN = 118480;
    parameter MAX_POWERUP = 17781; 

    // Registros CDC (Inmunidad anti-metaestabilidad)
    reg btn_jump_s1,  btn_jump_s2;
    reg btn_coin_s1,  btn_coin_s2;
    reg btn_death_s1, btn_death_s2;
    reg btn_win_s1,   btn_win_s2;
    reg btn_powerup_s1, btn_powerup_s2;

    
    always @(posedge clk_12m) begin
        btn_jump_s1    <= btn_jump;
        btn_jump_s2    <= btn_jump_s1;
        btn_coin_s1    <= btn_coin;
        btn_coin_s2    <= btn_coin_s1;
        btn_death_s1   <= btn_death;
        btn_death_s2   <= btn_death_s1;
        btn_win_s1     <= btn_win;
        btn_win_s2     <= btn_win_s1;
        btn_powerup_s1 <= btn_powerup;
        btn_powerup_s2 <= btn_powerup_s1;
    end

    reg playing_jump = 0, playing_coin = 0, playing_death = 0, playing_win = 0, playing_powerup = 0;
    reg btn_jump_prev = 0, btn_coin_prev = 0, btn_death_prev = 0, btn_win_prev = 0, btn_powerup_prev = 0;

    always @(posedge clk_12m) begin
        if (reset) begin
            playing_jump <= 0; playing_coin <= 0; playing_death <= 0; playing_win <= 0;
            addr_jump <= 0; addr_coin <= 0; addr_death <= 0; addr_win <= 0;
            btn_jump_prev <= 0; btn_coin_prev <= 0; btn_death_prev <= 0; btn_win_prev <= 0; playing_powerup <= 0; addr_powerup <= 0; btn_powerup_prev <= 0;
        end else begin
            btn_jump_prev  <= btn_jump_s2;
            btn_coin_prev  <= btn_coin_s2;
            btn_death_prev <= btn_death_s2;
            btn_win_prev   <= btn_win_s2;
            btn_powerup_prev <= btn_powerup_s2;

            if (btn_jump_s2 && !btn_jump_prev)     begin playing_jump <= 1; addr_jump <= 0; end
            if (btn_coin_s2 && !btn_coin_prev)     begin playing_coin <= 1; addr_coin <= 0; end
            if (btn_death_s2 && !btn_death_prev)   begin playing_death <= 1; addr_death <= 0; end
            if (btn_win_s2 && !btn_win_prev)       begin playing_win <= 1; addr_win <= 0; end
            if (btn_powerup_s2 && !btn_powerup_prev) begin playing_powerup <= 1; addr_powerup <= 0; end

            if (next_sample) begin
                if (playing_jump)  begin if (addr_jump >= MAX_JUMP - 1) playing_jump <= 0; else addr_jump <= addr_jump + 1; end
                if (playing_coin)  begin if (addr_coin >= MAX_COIN - 1) playing_coin <= 0; else addr_coin <= addr_coin + 1; end
                if (playing_death) begin if (addr_death >= MAX_DEATH - 1) playing_death <= 0; else addr_death <= addr_death + 1; end
                if (playing_win)   begin if (addr_win >= MAX_WIN - 1) playing_win <= 0; else addr_win <= addr_win + 1; end
                if (playing_powerup) begin if (addr_powerup >= MAX_POWERUP - 1) playing_powerup <= 0; else addr_powerup <= addr_powerup + 1; end
            end
        end
    end

    wire [15:0] bgm_period;
    wire bgm_enable;
    wire [15:0] out_bgm;

    // El secuenciador se congela y reinicia tanto en muerte como en victoria
    wire mute_bgm = (playing_death || playing_win);

    bgm_sequencer seq_inst (
        .clk_12m(clk_12m), .reset(reset || mute_bgm), .next_sample(next_sample),
        .note_period(bgm_period), .note_enable(bgm_enable)
    );

    square_wave_synth synth_inst (
        .clk_12m(clk_12m), .reset(reset || mute_bgm), .note_period(bgm_period),
        .note_enable(bgm_enable), .pcm_out(out_bgm)
    );

    // Tratar las entradas como señales con signo puro, sin dividirlas
    wire signed [15:0] s_jump  = playing_jump  ? data_jump  : 16'd0;
    wire signed [15:0] s_coin  = playing_coin  ? data_coin  : 16'd0;
    wire signed [15:0] s_death = playing_death ? data_death : 16'd0;
    wire signed [15:0] s_win   = playing_win   ? data_win   : 16'd0;
    wire signed [15:0] s_bgm   = (!mute_bgm)   ? out_bgm    : 16'd0;
    wire signed [15:0] s_powerup = playing_powerup ? data_powerup : 16'd0;

    reg signed [18:0] mix_sum; // Acumulador amplio para evitar desbordamiento

    always @(posedge clk_12m) begin
        mix_sum <= s_jump + s_coin + s_death + s_win + s_powerup + s_bgm;
    end

    // Saturador Digital Estricto (Clipping en lugar de Wrapping)
    assign audio_out = (mix_sum > 19'sd32767)  ? 16'sd32767  :
                       (mix_sum < -19'sd32768) ? -16'sd32768 :
                       mix_sum[15:0];
endmodule