# Análise comparativa: automation0 × Factorio

Data: 2026-12-15. Nada abaixo foi verificado no GameMaker (sem compilador no ambiente); as conclusões vêm de leitura do código, da auditoria econômica (`node tools/audit_economy.cjs`), dos testes do relay e de pesquisa sobre o Factorio.

Fontes do Factorio: [Controles](https://wiki.factorio.com/Controls), [Sistema de esteiras](https://wiki.factorio.com/Belt_transport_system), [Transport belts/Physics](https://wiki.factorio.com/Transport_belts/Physics), [Inserters](https://wiki.factorio.com/Inserters), [Splitter](https://wiki.factorio.com/Splitter). Valores do Factorio citados de memória (esteira amarela 15 itens/s, vermelha 30, azul 45) devem ser conferidos nessas páginas.

## 1. O que é o jogo, comparado

| | Factorio | automation0 |
|---|---|---|
| Objetivo | Lançar o foguete; sem derrota por tempo | Sobreviver pagando imposto a cada dia de 120 s; derrota se faltar dinheiro |
| Progressão | Pesquisa determinística com frascos de ciência | Cartas aleatórias por dia (3 opções, reroll pago) + tecnologias |
| Pressão externa | Inimigos e poluição | Imposto crescente |
| Mundo | Infinito, recursos finitos por mancha | Arquipélago procedural, recursos naturais que renascem por ilha |
| Logística | Esteiras com 2 faixas, inseridores, trens, robôs | Esteira de 1 item por célula, entrega direta, macacos, divisores com filtro/demanda |
| Energia | Rede elétrica, vapor, solar | Combustível, rede elétrica, solar, acumuladores |
| Multijogador | Cliente síncrono determinístico | Anfitrião autoritativo, relay só repassa |

A troca "pesquisa fixa" por "cartas aleatórias" e "foguete" por "imposto" muda o gênero para algo mais próximo de um roguelite de fábrica. Os problemas abaixo partem dessa escolha, não a contestam.

## 2. Logística: a maior diferença

- **Vazão**. No código (`obj_parent_construcao/Step_0.gml`, bloco `is_belt`), cada célula guarda 1 item e leva cerca de 1 s para passar adiante (`belt_progress` sobe `local_speed()/fps` por quadro). A vazão de uma linha é ~1 item/s (rápida 2, expressa 3, mais 15% por nível de "Logística"). No Factorio a esteira básica leva 15/s. Qualquer máquina que produza mais de 1 item/s (extrator com módulos, plantações em lote) satura a esteira. Vale checar com `tools/audit_economy.cjs` se alguma receita final produz acima da capacidade da esteira que a atende.
- **Sem faixas**. Não há lado esquerdo/direito nem carregamento lateral. Isso simplifica, mas elimina o puzzle de misturar dois insumos em uma linha (padrão central do Factorio). Os divisores com filtro e o modo "demanda" cobrem parte disso.
- **Modelo de puxar**. A célula de destino puxa o item da origem quando está vazia. É estável (não perde itens), mas no engarrafamento todas as células ficam cheias sem compressão contínua; a vazão cai para 1 item por "salto".
- **Sem esteira subterrânea**. Atravessar uma linha exige ponte de ilha ou desvio. O Factorio resolve com subterrâneas; sem um equivalente, linhas ficam entrelaçadas rápido. Sugestão: peça "túnel" curto (2–4 células), reaproveitando a lógica de pontes.
- **Entrega direta máquina→máquina**. Funciona como inseridor embutido e é boa para jogadores novos. O Factorio limita o que o inseridor coloca na máquina para não monopolizar a esteira; aqui não vi limite equivalente de insumos por máquina (confirmar em `put_item`/`local_stack_limit`).

## 3. Economia e balanceamento

- A auditoria mostra margens de 100–1500 moedas/min na indústria contra 24–135 na agricultura/cozinha/tecelagem depois do último ajuste (antes eram 10–45). A diferença ainda é grande no fim da cadeia industrial; "igualmente viáveis" depende de a indústria ser bem mais cara de montar (confirmar jogando).
- Itens de logística têm margem negativa de propósito (venda = metade do custo dos materiais). Está coerente, mas o item "montadora_logistica" chega a −2040/min na auditoria: se algum jogador o vender por engano, o jogo não avisa. Sugestão: confirmação ou aviso ao vender abaixo do custo.
- A derrota por imposto tem curva fixa (1,33 por dia no Clássico). O Factorio não pune o ritmo do jogador; aqui o jogador que escolhe um caminho lento (por exemplo só madeira) pode ser derrotado cedo. As cartas de caminho novas ajudam, mas é preciso jogar 15–20 dias em cada caminho para conferir.
- O sorteio de cartas por dia pode entregar combinações ruins. Há raras garantidas a cada 5 dias e evoluções sempre oferecidas quando disponíveis; um "azar" prolongado continua possível. Sugestão: contador de azar (pity) que aumenta o peso de cartas de caminhos que o jogador já usa.

## 4. Mecânicas mal implementadas ou vestigiais

1. **Reparo sem origem de dano.** Construções têm vida, mas a única coisa que as danifica é o próprio jogador (clique esquerdo ataca e demole) e eventualmente o convidado. Não há desgaste, clima ou inimigos. Kit de reparo, estação de manutenção e macacos reparadores servem só para desfazer golpes acidentais. Ou se cria uma fonte de dano (desgaste por uso, eventos de dia/noite, fauna hostil) ou se simplifica a mecânica. Hoje ela parece mais profunda do que é.
2. **Demolir com o botão esquerdo.** No Factorio, minerar é um gesto deliberado. Aqui um clique errado perto de uma máquina a danifica e, no último golpe, demole. Sugestão: exigir uma tecla ou ferramenta para demolir, ou pedir confirmação com a máquina cheia.
3. **Reparo vs. demolição (corrigido).** O reparo segurando o botão esquerdo, adicionado nesta sessão, entrava em conflito com o ataque: segurar o botão sobre uma máquina danificada também a atacava. Agora, com kit no inventário e uma construção danificada sob o mouse, o clique vira só reparo (`repair_hover`). Efeito colateral aceito: não dá para demolir com o botão esquerdo uma construção danificada enquanto você carrega kits; repare-a ou guarde os kits.
4. **Duas implementações para cada ação no online.** Rotação, colar configuração, reparo e abrir mochila existem uma vez em `obj_draw_GUI` (solo/anfitrião) e outra em `scr_lab_movement` (comandos do convidado e do servidor). Dois defeitos desta sessão vieram daí: o relógio e a interface do mundo online ficavam congelados porque o mundo novo nunca era marcado como pronto, e a tecla do inventário alternava duas vezes. Cada nova função precisa ser escrita nas duas pontas; vale um teste de regressão que compare o resultado dos dois caminhos.
5. **Buscas lineares dos macacos.** `worker_deliver` e as buscas de origem/destino percorrem todas as construções (`with (obj_parent_construcao)`) a cada tentativa (30 quadros por cabana). Com muitas cabanas e muitas máquinas o custo cresce com cabanas × construções. O jogo já tem um índice espacial (`world_index`); usá-lo reduziria isso.
6. **Jazida esgotada é permanente.** Com a prospecção removida, um extrator sem reserva precisa de outra jazida. O gerador natural cria novas por ilha, mas a taxa depende do bioma e do canal de recursos. Em ilhas pobres, o jogador pode ficar sem onde extrair. Acompanhar em jogo.

## 5. Qualidade de vida que o Factorio tem e o jogo não

- Copiar/colar de área e plantas de construção (blueprints) e construção por "fantasma".
- Desfazer/refazer.
- Conta-gotas (Q no Factorio; a tecla Q está livre agora).
- Estatísticas de produção por item e alertas de máquina parada (existe estado visual "Aguardando insumo" nas máquinas, mas não um painel).
- Mapa com visão geral das ilhas (o jogo tem a loja de ilhas em M).
- Filtros em todas as caixas, prioridade de entrada/saída (existe nos divisores).
- Atalhos por mouse: copiar configuração com Shift + botão direito e colar com Shift + esquerdo (aqui são C e V).

Já alinhados ao Factorio: WASD, E inventário, F interagir, R girar, barra 1–0, M mapa.

## 6. Código e engenharia

- Arquivos muito grandes: `scr_lab_movement.gml` (2338 linhas), `obj_draw_GUI` (Create 1350, Step 566), `obj_game/Create_0.gml` (1343), `scr_save.gml` (1319). Quebrar em módulos facilitaria revisão.
- Não há testes de GML. As únicas garantias automáticas são `static_check.py` (sintaxe/referências) e os testes do relay. Vários erros desta sessão só apareceriam jogando. Sugestão de próximo passo de engenharia: testes de simulação sem interface (economia, imposto, spawn) usando as mesmas funções puras.
- A economia usa números espalhados (preços em `obj_game/Create_0.gml`, receitas em `scr_add_to_inventory.gml`). A ferramenta de auditoria ajuda, mas faltam metas explícitas (por exemplo "todo caminho entre X e Y moedas/min por máquina no mesmo tier") e um teste que as imponha.

## 7. Recomendações em ordem de impacto

1. Dar uma fonte real de dano às construções (ou remover a mecânica de manutenção).
2. Demolição deliberada (tecla/ferramenta) para evitar perdas por clique.
3. Jogar 15 a 20 dias em cada caminho de build e ajustar com os números reais.
4. Esteira túnel e, depois, faixas ou "esteira prioritária" para variar a logística.
5. Índice espacial nas buscas dos macacos.
6. Copiar/colar de área e conta-gotas.
7. Testes de simulação para economia/spawn e teste de paridade entre os dois caminhos do online.

## 8. Atualização (itens 2 a 6 aplicados)

- **Demolição deliberada.** Demolir uma construção agora exige Shift + clique esquerdo (solo e online). Sem Shift aparece "Segure Shift para demolir". Com kits no inventário e uma construção danificada sob o mouse, o clique sem Shift repara; com Shift demole.
- **Balanceamento (sem poder jogar).** Cálculo com `tools/audit_economy.cjs` (modo Clássico): o imposto exige cerca de 120 moedas/min no dia 10, 1350 no dia 20 e 5100 no dia 30 (valores menores com Incentivo fiscal e afins). As margens por máquina (receitas com lucro) ficam assim: madeira 12–120/min (mediana 100), mineração 22–96 (70), agricultura/cozinha/tecelagem 24–140 (80), indústria 45–1496 (165). A fauna não aparece na auditoria porque o curral usa receita própria fora da tabela de receitas. **Conclusão:** até o dia 20 qualquer caminho atinge a meta com 10 a 20 máquinas; do dia 25 em diante só a ponta da indústria (centro de dados, integrador, fábrica de módulos) fecha o imposto com poucas máquinas. Madeira, mineração e agricultura precisariam de dezenas de máquinas de topo. Isso contradiz "todos igualmente viáveis" no fim do jogo. Corrigir exige receitas de topo novas nesses caminhos (itens de alto valor com sprite próprio) ou multiplicadores tardios; fica como decisão de design. Os números só se confirmam jogando 20 a 30 dias por caminho.
- **Esteira túnel e faixas.** Não implementados: a esteira túnel é uma construção nova e, pela regra do projeto, todo item/construção precisa de sprite exclusivo (e os sprites do dono não podem ser alterados). Fica pendente de arte.
- **Macacos mais eficientes.** As buscas das cabanas (alvos, entrega, reabastecimento, transporte) e da estação de manutenção deixaram de percorrer todas as instâncias do mundo e passaram a usar a consulta espacial do GameMaker (`collision_rectangle_list` / `collision_circle_list`). Os macacos base agora também colhem árvores e pedras sem a ferramenta; a ferramenta passou a acelerar a coleta em 33%.
- **Conta-gotas (Q).** Sobre uma construção, pega o mesmo tipo (se houver no inventário) e a mesma direção; Q enquanto posiciona cancela. Copiar/colar de área (plantas) não foi feito: exige uma interface nova de seleção e seria arriscado sem poder testar.
