# Desempenho — baseline e pendências

Não foi iniciada a fase 3 de otimização, pois a fase 2 ainda depende de SQL/GameMaker real. Não foram medidos FPS, frame time, consumo de rede/armazenamento, latência de gameplay nem estabilidade de partidas longas. O teste de 500 seeds, o teste de crafting e tempos do runner Node não equivalem a benchmark do jogo.

Hipóteses da auditoria prévia: reconstrução da rede elétrica e chamadas de roteamento; buscas de instâncias de construções e recursos; atualizações de UI; serialização de saves. Antes de otimizar, medir no mesmo runtime, seed, resolução e sequência de comandos, comparar paridade e conservar a ordem de atendimento. A fase 2 adicionou verificações de formato que têm custo linear nos campos visitados, limitando trabalho excessivo de entradas malformadas. Não existe medição comparativa de FPS para justificar uma alegação de ganho.
