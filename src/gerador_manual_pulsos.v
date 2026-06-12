module gerador_manual_pulsos (
    input  wire clk_27mhz,
    input  wire botao,
    output wire led
);

    // ============================================================
    // CONFIGURAÇÕES
    // ============================================================

    // Clock da Tang Nano 20K: 27 MHz
    //
    // Debounce de 20 ms:
    // 27.000.000 × 0,020 = 540.000 ciclos

    localparam integer DEBOUNCE_MAX = 540000 - 1;

    // Duração do pulso: 200 ms
    // 27.000.000 × 0,200 = 5.400.000 ciclos

    localparam integer PULSO_MAX = 5400000 - 1;


    // ============================================================
    // SINCRONIZAÇÃO DO BOTÃO
    // ============================================================

    // O botão é um sinal externo e assíncrono.
    // Estes dois flip-flops sincronizam o botão com o clock.

    reg botao_sync_1 = 1'b0;
    reg botao_sync_2 = 1'b0;

    always @(posedge clk_27mhz) begin
        botao_sync_1 <= botao;
        botao_sync_2 <= botao_sync_1;
    end


    // ============================================================
    // DEBOUNCE
    // ============================================================

    reg [19:0] contador_debounce = 20'd0;
    reg        botao_estavel     = 1'b0;

    always @(posedge clk_27mhz) begin

        // Se o botão sincronizado estiver igual ao estado estável,
        // não existe mudança para confirmar.

        if (botao_sync_2 == botao_estavel) begin
            contador_debounce <= 20'd0;
        end

        // Se o sinal permanecer diferente por 20 ms,
        // a mudança é considerada verdadeira.

        else if (contador_debounce == DEBOUNCE_MAX) begin
            botao_estavel     <= botao_sync_2;
            contador_debounce <= 20'd0;
        end

        else begin
            contador_debounce <= contador_debounce + 1'b1;
        end
    end


    // ============================================================
    // DETECÇÃO DA BORDA DE SUBIDA
    // ============================================================

    reg botao_anterior = 1'b0;

    wire botao_pressionado;

    assign botao_pressionado =
        botao_estavel && !botao_anterior;

    always @(posedge clk_27mhz) begin
        botao_anterior <= botao_estavel;
    end


    // ============================================================
    // GERADOR DO PULSO
    // ============================================================

    reg [22:0] contador_pulso = 23'd0;
    reg        estado_pulso   = 1'b0;

    always @(posedge clk_27mhz) begin

        // Um novo pulso é iniciado quando o botão é pressionado.
        // Enquanto já existir um pulso, novos comandos são ignorados.

        if (botao_pressionado && !estado_pulso) begin
            estado_pulso   <= 1'b1;
            contador_pulso <= 23'd0;
        end

        // Pulso ativo

        else if (estado_pulso) begin

            if (contador_pulso == PULSO_MAX) begin
                estado_pulso   <= 1'b0;
                contador_pulso <= 23'd0;
            end

            else begin
                contador_pulso <= contador_pulso + 1'b1;
            end
        end

        // Estado de repouso

        else begin
            contador_pulso <= 23'd0;
        end
    end


    // ============================================================
    // LED DA TANG NANO 20K
    // ============================================================

    // Os LEDs integrados são ativos em nível baixo:
    //
    // led = 0 -> LED aceso
    // led = 1 -> LED apagado
    //
    // Por isso o estado do pulso é invertido.

    assign led = ~estado_pulso;

endmodule