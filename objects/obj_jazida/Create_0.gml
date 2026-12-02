event_inherited();
// Jazidas duráveis: duas vagas no limite de recursos; desbloqueio diário futuro.
hp_max = 200;
hp = hp_max;
reserve_max = round(150*scr_current_island_rules().reserve_factor);
reserve = reserve_max;
prospected = false; // Reservas pagas não ocupam vagas do gerador natural.
// Sorteia uma única vez por jazida. Todos os blocos preservam esse tipo oculto.
block_type = choose("block_iron","block_copper","block_coal");
extract_block = function() {
    if (reserve <= 0) return "";
    reserve -= 1;
    return block_type;
};
