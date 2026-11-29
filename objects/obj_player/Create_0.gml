// Movimento
spd = 5;       // Velocidade máxima (pixels por frame)
acc = 0.5;     // Aceleração ao segurar uma direção (pixels por frame²)
dec_h = 1;     // Desaceleração horizontal ao soltar as teclas (2 * acc)
dec_v = 0.5;   // Desaceleração vertical ao soltar as teclas (1 * acc)
hspd = 0;      // Velocidade horizontal atual
vspd = 0;      // Velocidade vertical atual

// Combate (usado por obj_mouse)
dmg = 20;              // Dano por golpe
range = 224;           // Alcance do golpe em pixels
attack_cooldown = 40;  // Frames entre golpes

// Animação: o sprite tem 5 frames de direção (a esquerda é o espelho da direita)
// 0 = baixo, 1 = diagonal direita baixo, 2 = direita, 3 = diagonal direita cima, 4 = cima
image_speed = 0;
image_index = 0;
