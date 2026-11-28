// Controlador do jogo: dia, dinheiro, imposto e fim de jogo.

// --- Valores ajustáveis (placeholders de balanceamento) ---
day_length_seconds = 120;  // Duração de cada dia, em segundos
tax_base = 10;             // Imposto cobrado no fim do dia 1
tax_growth = 1.5;          // Multiplicador do imposto a cada dia até tax_percent_limit (1.5 = +50%)
tax_percent_limit = 1000;  // A partir daqui o imposto deixa de crescer em porcentagem
tax_step_a = 500;          // Aumento por dia depois do limite, até tax_step_a_limit
tax_step_a_limit = 2000;   // A partir daqui o aumento passa a ser tax_step_b
tax_step_b = 1000;         // Aumento por dia depois de tax_step_a_limit
starting_money = 0;

// Preço de venda de cada tipo de item
item_prices = {};
item_prices[$ "log"] = 1;
item_prices[$ "stone"] = 2;

// --- Estado ---
state = "playing";  // "playing", "paused" ou "game_over"
day = 1;
day_length = day_length_seconds * game_get_speed(gamespeed_fps);  // Em frames
day_timer = day_length;
money = starting_money;
days_survived = 0;  // Dias completos (preenchido no fim de jogo)
failed_tax = 0;     // Imposto que não pôde ser pago (preenchido no fim de jogo)

// Aviso temporário na tela
notice_text = "";
notice_timer = 0;

// Tela de fim de jogo: escolha da seed do próximo mundo
game_over_mode = "menu";  // "menu" (escolher) ou "typing" (digitando a seed)
seed_input = "";          // Seed digitada pelo jogador
seed_max_digits = 9;      // Máximo de dígitos da seed

/// Pausa o jogo: salva, congela tudo (este controlador continua ativo) e abre o menu de pausa
pause_game = function() {
    save_game();
    state = "paused";
    instance_deactivate_all(true);
    instance_create_depth(0, 0, -100, obj_menu, { in_game: true });
};

/// Despausa o jogo (o menu de pausa se fecha sozinho)
resume_game = function() {
    instance_activate_all();
    state = "playing";
};

/// Volta ao menu inicial (usado na tela de fim de jogo; o save foi apagado ao morrer)
go_to_menu = function() {
    instance_activate_all();
    room_goto(rm_menu);
};

/// Arredonda um imposto: de 0 a 5 (exclusive) vai para 5; de 5 a 10 (exclusive) vai para a dezena de cima
round_tax = function(_raw_tax) {
    // Arredonda pelo último dígito: de 0 a 5 (exclusive) vai para 5; de 5 a 10 (exclusive) vai para a dezena de cima
    var units = _raw_tax mod 10;
    var tens = _raw_tax - units;

    if (units == 0 || units == 5) {
        return _raw_tax;
    }
    if (units < 5) {
        return tens + 5;
    }
    return tens + 10;
};

/// Imposto cobrado no fim do dia informado
get_tax = function(_day) {
    var tax = tax_base;

    // Calcula dia a dia a partir do primeiro
    for (var d = 2; d <= _day; d++) {
        if (tax < tax_percent_limit) {
            // +50% por dia, sem passar do limite
            tax = min(round_tax(tax * tax_growth), tax_percent_limit);
        } else if (tax < tax_step_a_limit) {
            // +500 por dia, sem passar de 2000
            tax = min(tax + tax_step_a, tax_step_a_limit);
        } else {
            // +1000 por dia, constante
            tax += tax_step_b;
        }
    }
    return tax;
};

/// Mostra um aviso por 3 segundos
show_notice = function(_text) {
    notice_text = _text;
    notice_timer = 3 * game_get_speed(gamespeed_fps);
};

/// Vende uma quantidade de um tipo de item (arrastado para o espaço da caixa de venda). Retorna o total ganho.
sell_item = function(_type, _qty) {
    var price = item_prices[$ _type];

    // Item sem preço não é vendido
    if (price == undefined) {
        show_notice("Esse item nao pode ser vendido");
        return 0;
    }

    var total = price * _qty;
    money += total;
    show_notice("Vendido: +" + string(total) + " moedas");
    return total;
};

/// Começa um novo mundo com a seed informada: a ilha é gerada de novo ao reiniciar a sala
start_new_world = function(_seed) {
    global.world_seed = _seed;
    global.continue_game = false;
    room_restart();
};

/// Cobra o imposto do dia: paga e começa o próximo dia, ou termina o jogo
end_day = function() {
    var tax = get_tax(day);

    if (money >= tax) {
        money -= tax;
        show_notice("Dia " + string(day) + " completo - imposto pago: " + string(tax));
        day += 1;
        day_timer = day_length;
        save_game();  // Salva automaticamente no começo de cada dia
    } else {
        state = "game_over";
        save_delete();  // Quem morre não pode continuar aquele jogo
        failed_tax = tax;
        days_survived = day - 1;
        instance_deactivate_all(true);  // Congela o jogo (este controlador continua ativo)
    }
};
