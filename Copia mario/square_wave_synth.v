module square_wave_synth (
    input wire clk_12m,
    input wire reset,
    input wire [15:0] note_period,
    input wire note_enable,
    output reg [15:0] pcm_out
);
    reg [15:0] counter;
    reg wave_state;
    
    // Registros para el Procesamiento de Señal (DSP)
    reg [15:0] prev_period;
    reg [15:0] amplitude;
    reg [10:0] envelope_timer;

    always @(posedge clk_12m) begin
        if (reset) begin
            counter <= 0;
            wave_state <= 0;
            pcm_out <= 0;
            prev_period <= 0;
            amplitude <= 0;
            envelope_timer <= 0;
        end else if (note_enable && note_period > 0) begin
            
            // 1. Detección de nueva nota (Trigger)
            if (note_period != prev_period) begin
                amplitude <= 16'h1FFF; // Ataque instantáneo (Volumen máximo)
                prev_period <= note_period;
                envelope_timer <= 0;
            end
            
            // 2. Oscilador (Generación de la frecuencia)
            if (counter >= note_period) begin
                counter <= 0;
                wave_state <= ~wave_state;
            end else begin
                counter <= counter + 1;
            end
            
            // 3. Generador de Envolvente (Decaimiento Lineal)
            // Reloj base 12.288 MHz / 500 = ~24,500 restas por segundo.
            // 8191 de amplitud máxima / 24500 = La nota se desvanece a 0 en ~0.33 segundos.
            envelope_timer <= envelope_timer + 1;
            if (envelope_timer == 11'd1500) begin
                envelope_timer <= 0;
                if (amplitude > 0) amplitude <= amplitude - 1;
            end
            
            // 4. Amplificador Controlado por Voltaje (VCA Digital)
            // En lugar de usar constantes fijas, multiplicamos la onda por la envolvente.
            // (~amplitude + 1) es el complemento a dos para el ciclo negativo.
            pcm_out <= wave_state ? amplitude : (~amplitude + 1);
            
        end else begin
            pcm_out <= 0;
            prev_period <= 0; // Resetea el trigger para la siguiente nota
        end
    end
endmodule