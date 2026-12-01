// Epoch único antes dos Steps de todas as máquinas.
power_frame += 1;
// Congela a oferta solar para todos os consumidores deste frame.
var phase = 1-clamp(day_timer/max(1,day_length),0,1);
solar_output = (phase >= 0.08 && phase < 0.80) ? 2 : 0;
