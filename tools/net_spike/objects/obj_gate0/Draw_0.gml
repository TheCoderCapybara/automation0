draw_set_colour(c_white);
draw_text(24, 16, "Automation0 - Gate 0");
for (var _i = 0; _i < array_length(gate_results); _i++) {
    draw_text(24, 48 + 19 * _i, gate_results[_i]);
}
draw_text(24, 450, gate_status == "done" ? "Fim. Copie as linhas A0 GATE0 do painel Output." : "Executando os ecos em loopback...");
