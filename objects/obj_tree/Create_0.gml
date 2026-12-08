event_inherited();

// Sorteia o visual da árvore (imagem parada): todos os frames têm a mesma chance
image_speed = 0;
image_index = irandom(image_number - 1);

// Os troncos caem assim que a árvore começa a cair (true depois de soltá-los)
drops_done = false;