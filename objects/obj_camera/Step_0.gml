// Zoom só no mundo: a roda continua reservada ao crafting quando o inventário está aberto.
if (instance_exists(obj_draw_GUI) && !obj_draw_GUI.show_inventory && !obj_draw_GUI.land_mode) {
    zoom = clamp(zoom+(mouse_wheel_up()-mouse_wheel_down())*0.15,0.65,2.5);
}
// A resolução mudou (nas configurações): ajusta a visão à nova proporção
if (view_w != round(global.view_w / zoom) || view_h != round(global.view_h / zoom)) {
    view_w = round(global.view_w / zoom);
    view_h = round(global.view_h / zoom);
    camera_set_view_size(camera, view_w, view_h);
}
// A resolução física pode mudar sem alterar a proporção da câmera.
if (view_wport[0]!=global.screen_w) view_wport[0]=global.screen_w;
if (view_hport[0]!=global.screen_h) view_hport[0]=global.screen_h;
settings_sync_render();

if (!instance_exists(obj_target)) exit;

// Segue o alvo suavemente
x = lerp(x, obj_target.x, follow_speed);
y = lerp(y, obj_target.y, follow_speed);

// Alinha a pixels inteiros e mantém a visão dentro da sala
var cam_x = clamp(floor(x - view_w / 2), 0, max(0,room_width - view_w));
var cam_y = clamp(floor(y - view_h / 2), 0, max(0,room_height - view_h));

camera_set_view_pos(camera, cam_x, cam_y);
