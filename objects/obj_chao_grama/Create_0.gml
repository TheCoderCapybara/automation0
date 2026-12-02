event_inherited();

// Sorteia o visual do tile (imagem parada): o 1º frame tem 3/4 de chance e os outros 3 dividem o resto
image_speed = 0;
if (irandom(3) < 3) {
    image_index = 0;
} else {
    image_index = irandom_range(1, 3);
}

// Visual apenas; o frame original continua persistido no save.
terrain_biome="mixed";
