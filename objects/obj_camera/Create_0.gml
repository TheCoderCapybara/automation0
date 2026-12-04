obj_target = obj_player;

// Carrega as configurações (só na primeira vez) e aplica o vídeo escolhido:
// tela cheia ou janela, resolução, visão e superfície da aplicação
settings_init();
if (!scr_lab_world_active()) settings_apply_video();

// Zoom da câmera: 1.5 deixa tudo 1,5 vez maior (a visão mostra 1/1,5 da área)
zoom = 1.5;

// Tamanho da visão: acompanha a proporção da tela (ultrawide mostra mais mapa nas laterais)
view_w = round(global.view_w / zoom);
view_h = round(global.view_h / zoom);

// Suavidade do seguimento por frame (0 = parado, 1 = instantâneo)
follow_speed = 0.05;

camera = camera_create();
camera_set_view_size(camera, view_w, view_h);
view_enabled = true;
view_visible[0] = true;
view_camera[0] = camera;
view_wport[0] = global.screen_w;
view_hport[0] = global.screen_h;
view_xport[0]=0;
view_yport[0]=0;
settings_sync_render();

// Começa centralizada no alvo
if (instance_exists(obj_target)) {
    x = obj_target.x;
    y = obj_target.y;
} else {
    x = 0;
    y = 0;
}
camera_set_view_pos(camera, x - view_w / 2, y - view_h / 2);
