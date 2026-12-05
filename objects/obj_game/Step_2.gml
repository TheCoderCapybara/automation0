// Fim do frame: energia, metas, imposto e save veem o mesmo estado industrial.
if (!world_ready || state != "playing" || array_length(pending_upgrades) > 0) exit;
// No cooperativo, o relógio, a energia, as metas e o imposto pertencem ao anfitrião
if (scr_lab_guest()) exit;
charge_batteries();
progress_check_timer += 1;
if (progress_check_timer >= game_get_speed(gamespeed_fps) || day_timer <= 1) {
    progress_check_timer = 0;
    check_progress();
}
day_timer -= 1;
if (day_timer <= 0) end_day();
