// Câmeras criadas em código não são liberadas automaticamente ao mudar de sala.
if (view_camera[0] == camera) {
    view_visible[0] = false;
    view_camera[0] = -1;
}
camera_destroy(camera);
