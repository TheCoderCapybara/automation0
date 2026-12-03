if (scr_fx_enabled()) {
    draw_set_color(make_color_rgb(24,34,33)); draw_set_alpha(0.22);
    draw_ellipse(x-9,y+7,x+9,y+12,false);
    draw_set_alpha(1); draw_set_color(c_white);
}
draw_self();
