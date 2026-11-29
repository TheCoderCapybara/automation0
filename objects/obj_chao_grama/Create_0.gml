event_inherited();

// Sorteia o visual do tile (imagem parada): o 1º frame tem 1/2 de chance e os outros 3 dividem o resto
image_speed = 0;
if (irandom(1) == 0) {
    image_index = 0;
} else {
    image_index = irandom_range(1, 3);
}
