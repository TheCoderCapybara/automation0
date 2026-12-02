# Automation0 — expansão industrial / roteiro de teste

Versão de desenvolvimento, sem encerramento após o supercomputador. A falha fiscal continua encerrando a partida. Cada um dos quatro mundos tem save independente; o perfil de carreira é compartilhado e separado dos mundos.

## Executar

1. Atualize a branch ux-hotbar-review (git switch ux-hotbar-review; git pull origin ux-hotbar-review) e abra Automation0.yyp no GameMaker.
2. Compile e execute pelo IDE. Para um diagnóstico estático adicional, rode python tools/validate_project.py na raiz do projeto.
3. Faça backup dos arquivos de save antes de testar uma versão nova. O save legado (save.json) aparece no slot 1. Crie um mundo em outro slot e confirme que o slot 1 permanece intacto.

## Controles

| Ação | Controle |
|---|---|
| Inventário | Q (configurável) |
| Hotbar | Clique no slot ou teclas 1–0; clique direito limpa o atalho |
| Fixar construção na hotbar | Com inventário aberto, selecione a construção e clique no slot da barra, ou passe o cursor sobre o item e pressione 1–0; inicia o posicionamento imediatamente |
| Construir esteiras em sequência | Mantenha o clique esquerdo durante o posicionamento |
| Atacar / colocar | Clique esquerdo |
| Abrir máquina / cancelar construção | Clique direito |
| Posicionar estrutura | Duplo clique sobre o item no inventário |
| Girar estrutura | R |
| Reparar com uma pedra | H (sobre a estrutura) |
| Comprar ilhas | Inventário → Comprar ilhas → setor disponível |
| Construir pontes | Logística → Terreno → fabricar ponte (5 tábuas); selecionar como construção na hotbar ou no inventário |
| Rede elétrica | Automática ao selecionar ou inspecionar estrutura elétrica |
| Estado das máquinas | Automático ao inspecionar a estrutura |
| Zoom | Roda do mouse no mundo |
| Crafting | Clique esquerdo: 1; direito: 5; Shift + esquerdo: máximo |
| Cancelar pedido pendente | Clique direito no ícone da fila de crafting |
| Melhoria diária | 1, 2 ou 3; T para sortear novas opções (uma vez, com custo) |
| Fechar painel / cancelar / pausar | Esc |

## Menu Jogar e quatro mundos

- Os quatro cartões aparecem em uma coluna: mundos vazios têm fundo transparente; mundos ocupados exibem dia atual, moedas e modo econômico.
- Clique no mundo ocupado para continuar diretamente; clique em um vazio para abrir a criação usual (seed, recursos iniciais e modo econômico).
- O slot 1 utiliza o arquivo legado `save.json`; os slots 2, 3 e 4 usam `save_2.json`, `save_3.json` e `save_4.json`.
- O botão Excluir exige confirmação e afeta somente o mundo indicado. Arquivos inválidos ficam identificados, não são tratados como vazios.
- As conquistas e configurações permanecem compartilhadas entre mundos.

### Checklist de regressão
- [ ] Abra Jogar sem saves: confira os quatro cartões transparentes, hover e botão Voltar.
- [ ] Com um save legado, confirme que ele aparece no slot 1 com dia e moedas corretos.
- [ ] Crie quatro mundos com seeds e modos distintos. Alterne entre eles; confira dia, dinheiro, inventário, hotbar e construções independentes.
- [ ] Abra um slot vazio, digite seed e volte antes de começar: nenhum arquivo deve ser criado.
- [ ] Pause, feche a janela e continue em diferentes slots. Teste também a gravação do reroll diário.
- [ ] Perca um mundo por imposto: apenas o slot ativo deve ficar vazio. Reinicie a partida a partir do fim de jogo e confira o slot reutilizado.
- [ ] Cancele uma exclusão e depois confirme a exclusão de um mundo de teste. Confira que os outros três e as conquistas não foram alterados.
- [ ] Com backup, simule um arquivo inválido em um slot: deve aparecer "Save inválido", sem ser sobrescrito automaticamente.
- [ ] Confira as bordas, textos e hitboxes dos cartões em 1280x720, 1024x768, 1920x1080 e ultrawide.

## Revisão visual e conquistas

- [ ] No menu inicial, abra Conquistas. Confira as nove condições, estados bloqueado/desbloqueado, total e recorde clássico. Volte por botão e Esc.
- [ ] Desbloqueie uma conquista em uma partida e volte ao menu; ela deve persistir depois de reiniciar o jogo e de criar outro mundo.
- [ ] Revise menu inicial, pausa, novo jogo, fim de jogo, configurações, lista de resoluções e confirmação de saída. Verifique títulos, legendas dos modos e botões sem sobreposição.
- [ ] Em 1280x720, 1366x768, 1920x1080, 1024x768 e ultrawide, verifique HUD, hotbar, inventário, venda, tooltips, fila e painéis laterais. Teste também redimensionar a janela.
- [ ] Teste quantidades de 1, 99, 999 e valores maiores nos slots de entrada, saída, combustível, inventário, fila e hotbar; os números devem permanecer dentro do slot, sem fundo preto e com contorno fino para legibilidade.
- [ ] Confira nomes e descrições longos, filtros, receitas com cinco ingredientes, custos de módulos, notificações e detalhes das receitas.
- [ ] Monte máquinas de 32 e 64 px encostadas; veja barras de vida, construção, setas ao passar o cursor e mercadorias sobre esteiras. O restante das setas deve permanecer oculto até inspeção.
- [ ] Verifique os cinco sentidos de corrida do personagem e os frames de rotação das máquinas, com atenção ao canal alfa e às bordas dos sprites.
- [ ] Confira a tela temporária de compra de ilhas; teste cliques próximos ao HUD.
- [ ] Execute `python tools/validate_project.py`: além das dimensões dos PNGs, o validador confere limites das máscaras e origens.

Inspeção desta revisão: 79 recursos de sprite (metadados e primeiro frame de cada recurso); correção da máscara da árvore, dos encaixes de textos e de sobreposições de interface e indicadores. Os demais frames, a composição em movimento e a compilação ainda precisam ser testados no GameMaker.

## Prioridade — revisão de interface e compilação

- [ ] Compile primeiro: confira que o evento Step de obj_game não apresenta os erros unexpected symbol "}" e malformed assignment.
- [ ] Confirme ausência de contratos, pesquisas, minimapa e botões de monitoramento. Verifique Esc para sair de modos contextuais.
- [ ] Fixe uma construção em cada posição da hotbar, inclusive 0; selecione por mouse e teclado e limpe com botão direito.
- [ ] Confirme que fixar um atalho não consome itens, que a quantidade acompanha o inventário e que selecionar um item sem estoque não cria estruturas.
- [ ] Teste cliques no HUD e na hotbar sobre objetos do mundo: não devem atacar ou construir inadvertidamente.
- [ ] Posicione uma sequência de esteiras mantendo o clique pressionado; teste bloqueios, falta de estoque e cancelamento.
- [ ] Abra uma máquina elétrica e confira a abertura automática da visualização da rede.
- [ ] Teste hotbar durante a escolha diária de melhorias, resoluções diferentes e save/reload; registre qualquer conflito ou perda de configuração.

Status: revisão estática; compilação e testes no GameMaker pendentes.

## Progressão sugerida

- **Início:** colher troncos/pedras, vender recursos, fabricar serraria, depósito e replantadora. Observe o primeiro marco por produzir tábuas, sem recompensa em moedas. Reserve moedas para o imposto.
- **Mineração:** a partir do dia 2, procure jazidas. Triture os blocos; funda minério de ferro/cobre e selecione o modo de placas/fios na prensa. A caixa de venda pode receber carga por uma entrada direcional.
- **Automação:** colhedora próxima a árvores, pedreira próxima a rochas, carvoaria para carvão vegetal, depósitos com exportação ligada e filtros de divisor. Use um gerador e postes para alimentar máquinas sem abastecer cada uma manualmente. Um gerador atende até quatro consumidores simultaneamente.
- **Computação:** fábrica de componentes, montadora de motores/circuitos, laboratório de processadores e integrador de servidores/supercomputadores. Continue a produzir, vender e ampliar a ilha após produzir o primeiro supercomputador.
- **Carreira:** conquistas ficam em automation_profile.json mesmo após perder um mundo. Complete cinco dias para desbloquear a abertura florestal; produza ferro para desbloquear a abertura rochosa. São perfis permanentes do mundo, com bônus e penalidades na geração natural.

## Checklist de integração no GameMaker

- [ ] Compile sem erros de recurso ou GML.
- [ ] Inicie três seeds diferentes. Confira a ilha inicial, a caixa de venda, os recursos iniciais e o acesso ao terreno.
- [ ] Colha recursos e pague o imposto do primeiro dia. No próximo dia, confirme que o relógio congela na escolha das melhorias; escolha uma, salve e recarregue.
- [ ] Faça reroll, confirme o custo e a impossibilidade de repetir no mesmo dia; saia e continue para conferir a persistência.
- [ ] Fabrique um lote de construções, cancele parte da fila e compare os materiais antes/depois. Teste com inventário cheio, incluindo itens devolvidos ao chão.
- [ ] Confirme que posicionar e cancelar estruturas não provoca ataques acidentais. Gire e repare uma máquina já colocada.
- [ ] Replantadora: espere o crescimento, confira centralização, colha e verifique o novo ciclo. Não deve consumir vaga de recurso natural.
- [ ] Teste colhedora/pedreira com recurso ausente, saída cheia, combustível vazio e dois coletores próximos ao mesmo recurso. Nenhum item deve duplicar.
- [ ] Verifique as três espécies de jazida e o desbloqueio a partir do dia 2. O tipo bruto não deve ser revelado pelo sprite.
- [ ] Monte uma linha extrator > esteira > triturador > esteira > depósito. Teste curvas, divisor, unificador, filtro e bloqueio quando o destino estiver cheio.
- [ ] Ligue/desligue a exportação do depósito. Direcione a saída para a caixa de venda e compare unidades e moedas.
- [ ] Teste prensa, montadora e integrador nos dois modos. Mudar o modo deve interromper somente a receita corrente, sem perder materiais.
- [ ] Alimente um gerador com carvão. Confirme rede com um, quatro e cinco consumidores, combustível alternativo local, rede desligada, destruição de poste e conexão de um segundo gerador.
- [ ] Compre ilhas adjacentes, construa pontes de tábuas e verifique preço, deslocamento, recursos e save.
- [ ] Salve com itens em transporte, produção parcial e máquinas abastecidas. Reabra e compare a quantidade total de itens, orientações e progresso.
- [ ] Produza um supercomputador: o mundo deve continuar. Verifique as recompensas automáticas e o perfil de carreira após perder ou iniciar outro mundo.
- [ ] Examine os sprites no mundo e no inventário; rotacione as máquinas, curvas e junções em todas as direções.

## Limites conhecidos desta entrega

- A ilha é expansível dentro dos limites da sala atual; ainda não há geração infinita ou biomas completos.
- O diagnóstico visual é uma estimativa de estado local, não um simulador de gargalos ou medidor elétrico preciso.
- A rede opera com quatro consumidores por gerador por frame; a alocação depende da ordem dos eventos e ainda pode receber um escalonador mais justo.
- Filas legadas sem o custo reservado usam a receita atual no cancelamento; filas novas guardam o custo original.
- As mudanças passaram por inspeção estática e verificação de referências. Compilação, testes de jogabilidade, economia de longo prazo e validação de FPS ainda exigem o runtime do GameMaker.


## Revisão de simplificação e expansão de ilhas

- O HUD exibe informações essenciais (dia, tempo, moedas e imposto); não há botões de monitoramento, contratos ou pesquisa. As caixas anteriormente vinculadas a pesquisas voltam a vender normalmente. Recompensas já obtidas permanecem no dinheiro salvo.
- A rede elétrica aparece ao posicionar/segurar uma estrutura compatível ou inspecioná-la. Indicadores locais aparecem durante inspeção, sem painel global.
- Compra de ilhas inspirada em Forager: setores de tamanho variável, terra separada por água e pontes de 5 tábuas por trecho. O preço é fixado pela seed, pela área de terra e pela distância ao centro da ilha inicial: 5 × ceil((10 + área + 0,8 × distância em tiles)/5). Não depende da ordem de compra.
- O arquipélago procedural v2 divide a sala em 5 × 3 setores de largura e altura variáveis. Cada ilha cresce por uma fronteira conectada a partir do núcleo; o contorno usa campo elíptico, orientação e ruído. Uma margem de água separa os setores. O núcleo inicial contém pelo menos 5 × 5 tiles contíguos. A tela de compra mostra as formas e preços reais. Recursos surgem somente em terra conectada ao jogador por grama e pontes; o limite cresce com a área alcançável. Saves antigos preservam todos os tiles e pontes; setores que intersectam terra existente são marcados como adquiridos.
- Componentes: 26 receitas manuais derivadas das receitas industriais existentes (incluindo as duas alternativas de componente industrial). Insumos e rendimento por lote são iguais, duração base é exatamente duas vezes o tempo da máquina. Filas guardam a receita escolhida para devolução correta dos materiais.
- Menu inicial: botões deslocados 84 px para baixo; telas secundárias preservadas. Ícones de inventário são escalados proporcionalmente para caber no espaço reservado.

### Testes de regressão

- [ ] Inicie mundo novo; confirme que a ilha inicial tem água ao redor, caixa de venda e recursos acessíveis.
- [ ] Abra Inventário → Comprar ilhas; selecione setor vizinho com e sem moedas, verifique preço específico pela área/distância, estabilidade após outras compras e impossibilidade de comprar novamente.
- [ ] Com 4 tábuas tente fabricar uma ponte (deve falhar); com 5, confira a reserva dos materiais, aguarde a fabricação, posicione o item e atravesse até a ilha comprada, cancele o modo, salve e recarregue. Confirme que não há sobreposição ou travessia no mar.
- [ ] Abra mundo legado; confirme que o terreno antigo, máquinas, estoque, dinheiro e perfil permanecem. Caixas antigas de pesquisa devem vender normalmente.
- [ ] Coloque poste, gerador, painel solar, acumulador, esteira e máquina de produção: a rede surge quando relevante e some ao cancelar. Confira também inspeção com clique direito.
- [ ] Fabrique tábuas, barras, fios, componentes e itens avançados manualmente. Compare tempos BASE: fio de cobre 6 s; barra de ferro 8 s; servidor 24 s; núcleo de dados 70 s. Confira quantidades por lote e consumo.
- [ ] Enfileire e cancele duas receitas alternativas de componente industrial; confirme devolução exata de cada conjunto de materiais, sem duplicação.
- [ ] Teste ícones de 24, 32 e 64 px na grade, hotbar, fila e slots industriais.
- [ ] Verifique os quatro botões do menu inicial e seus cliques em várias resoluções; telas secundárias não devem mudar.
- [ ] Teste módulo, prospecção a partir do dia 2, depósito e rede solar/acumulador; a remoção de pesquisas não deve bloquear essas mecânicas.

Referências de design: https://forager.fandom.com/wiki/Lands e https://forager.fandom.com/wiki/Bridge (compra de terra e travessia). Implementação adaptada à economia e aos recursos de Automation0.

## Arquipélago procedural v2 — regressão

- [ ] Crie dois mundos com a mesma seed e cenário; compare setores, silhuetas, preços, posição inicial e recursos iniciais. Crie outros com seeds distintas.
- [ ] Confira a separação por água entre todas as ilhas e a ausência de terra isolada no interior de cada ilha.
- [ ] Compare área e distância das ofertas. Compre em ordem diferente em dois saves com a mesma seed; o preço de cada ilha deve permanecer fixo.
- [ ] Compre uma ilha, ainda sem ponte: recursos novos não devem aparecer nela até conectá-la. Após construir a ponte, verifique a capacidade de recursos.
- [ ] Salve e recarregue após comprar ilhas e construir pontes; compare o mapa de compra, preços, dinheiro, tiles, recursos e itens.
- [ ] Carregue saves anteriores à revisão: preserve terreno real, pontes, recursos e máquinas. Verifique a migração de setores ocupados.
- [ ] Execute opcionalmente `node tools/test_archipelago.js` (Node.js). A simulação matemática do código testa 500 seeds, 7.500 ilhas, determinismo, conectividade, limites e preços. Na revisão atual: 18–133 tiles por ilha; 40–155 moedas para ilhas compráveis. Não substitui a compilação GML ou os testes no GameMaker.

## Organização do crafting e ícones — revisão

- Três abas: Logística (terreno, armazenamento, transporte e energia), Produção (extração, refino, montagem e tecnologia) e Componentes (básicos, minérios, metais, mecânica, eletrônica e computação). 29 receitas de construção e 26 industriais manuais, 54 produtos distintos. Variantes permanecem juntas.
- Cada família ocupa uma linha própria, com rolagem por linhas; receitas indisponíveis continuam na mesma posição. Contador indica os lotes fabricáveis com os ingredientes atuais, sem fabricação recursiva. As receitas manuais continuam com o dobro do tempo-base industrial.
- Ponte agora é item de inventário, custa 5 tábuas e 5 segundos de fabricação por trecho, aceita hotbar, fabricação em lotes, cancelamento de fila e posicionamento contínuo. Colocação consome 1 ponte, não tábuas. Continua sendo piso transitável, sem portas/combustível; saves antigos preservam as pontes colocadas.
- Ícones usam área útil do frame conforme recorte informado por sprite_get_uvs, com escala uniforme, margem de 4 px de cada lado e quantidade sobreposta em branco com contorno fino, sem fundo preto. Se não houver recorte, usa-se o tamanho completo do sprite.

### Testes
- [ ] Percorra as três abas, inclusive a última família de Componentes. Verifique que faltas de insumos não movem as receitas.
- [ ] Confira as duas receitas de componente industrial lado a lado e respectivos custos; fabrique e cancele pedidos distintos.
- [ ] Fabrique pontes com 4/5/10 tábuas; confira lotes, tempo, estoque e reembolso por cancelamento. Fixe na hotbar, posicione em sequência na água, teste bloqueios sobre grama e pontes existentes, salve e recarregue.
- [ ] Confira ícones de máquinas, minérios e ponte em todos os slots; teste sprites com origens distintas e margens transparentes. Verifique proporção, bordas e legibilidade dos números em várias resoluções.
- [ ] Confira rolagem, detalhes de receita com cinco ingredientes, hitboxes e cliques próximos às abas.

Referências: https://lua-api.factorio.com/latest/prototypes/ItemGroup.html ; https://lua-api.factorio.com/latest/prototypes/ItemSubGroup.html ; https://wiki.factorio.com/Crafting ; https://wiki.factorio.com/Controls ; https://forums.factorio.com/viewtopic.php?t=134845 ; https://manual.gamemaker.io/lts/en/GameMaker_Language/GML_Reference/Asset_Management/Sprites/Sprite_Information/sprite_get_uvs.htm .

## Auditoria de estabilidade — dezembro de 2026

- Varredura inicial: 113 arquivos GML, 7.065 linhas (incluindo linhas finais vazias); verificação de delimitadores, referências de assets e sistemas removidos. Não equivale a compilação GML.
- Salvamento: gravação verificada em temporário, substituição com cópia .bak, recuperação se a troca for interrompida, liberação de buffers em erros. Um arquivo principal corrompido não é substituído silenciosamente por backup. Exclusão remove os arquivos de recuperação. Faça backup manual antes de testar.
- Validação: quantidades inteiras positivas, slots duplicados, fila e ingredientes reservados, tipos de objetos na restauração e tratamento do planejamento de ilhas dentro do bloco de falha de carregamento.
- Autosave não altera a pilha na mão. Falha ao salvar durante tentativa de pausa deixa o mundo aberto e mostra aviso. Eventos industriais e de crafting aguardam mundo pronto.
- Crafting: totais do inventário compartilhados na atualização da grade; custos repetidos agregados. Prévia dos ícones usa arredondamento da dimensão recortada. Ponte valida ocupação industrial antes do posicionamento.

### Regressões prioritárias

- [ ] Em cópia de teste dos saves, salve duas vezes e confira arquivo principal e .bak. Interrompa uma troca simulada (principal ausente, backup existente); confira que o slot não aparece vazio.
- [ ] Com principal inválido e backup válido, confira que o slot permanece inválido, sem recuperação silenciosa. Exclua o slot explicitamente e verifique que principal, .bak e .tmp foram removidos.
- [ ] Salve durante arrasto de pilha e confira que a mão não muda. Continue e confira conservação do estoque.
- [ ] Simule uma falha de gravação; confira aviso e ausência de saída silenciosa ao pausar.
- [ ] Carregue um mundo com fila, máquinas, combustível, recursos, pontes e melhorias pendentes. Verifique o primeiro frame e o relógio.
- [ ] Confira fabricação das variantes de componentes, quantidades, cancelamento e posição dos ícones nas três abas.
- [ ] Rode o validador Python e o teste matemático do arquipélago. A simulação do arquipélago (500 seeds / 7.500 ilhas) e nove cenários de arquivos/buffers simulados passaram; o segundo teste não usa o sistema de arquivos real do GameMaker.

A compilação, FPS, comportamento de APIs de arquivo no sandbox do GameMaker e testes de jogabilidade permanecem pendentes.

## Kit de reparo e seleção imediata pela hotbar

- Logística → Manutenção: 2 tábuas + 1 pedra, 3 s, rendimento 1 kit. H sobre construção danificada ao alcance consome 1 kit e restaura até 25 HP. Sem kit ou com HP máximo não consome recursos.
- Atribuir construção à hotbar por clique, arrasto ou número fecha o inventário e entra no modo de posicionamento. A referência não duplica nem reserva itens. O clique de seleção não coloca uma construção no mundo.
- [ ] Fabrique, cancele e salve kits de reparo; teste reparo com estoque zero, dano menor que 25, dano maior que 25 e HP cheio. Confira que pedra não é consumida diretamente.
- [ ] Atribua máquinas e pontes à hotbar pelos três métodos; verifique início imediato de posicionamento, estoque inalterado, cancelamento, cliques protegidos e persistência após recarregar.

## Atualização industrial: dias, materiais e máquinas

- Escolha diária: clique no cartão da melhoria; botão de novas opções também por mouse. Tecnologia é liberada automaticamente com a passagem dos dias. Receitas futuras permanecem visíveis com D2–D8 e não podem ser enfileiradas antes do dia indicado. Máquinas já construídas em saves antigos permanecem operantes.
- Oito construções novas: Compactadora, Metalúrgica, Extrusora, Caldeiraria, Oficina elétrica, Montadora de precisão, Esteira rápida, Estação de manutenção. Doze produtos novos: Tábua reforçada, Briquete, Aço, Liga metálica, Resina industrial, Isolante, Chassi, Tubo metálico, Bobina, Célula de energia, Atuador, Controlador. Cada máquina de processamento possui duas receitas selecionáveis e fabricação manual com tempo dobrado. Esteira rápida tem velocidade base 2×; estação consome um kit e energia para restaurar até 25 HP de outra estrutura em 112 px, com intervalo de 2 s.
- Briquetes duram 24 s como combustível. A serraria agora tem portas de entrada/saída; indicadores animados de atividade e ícone flutuante após conclusão de lote, extração, colheita e manutenção. Arte própria em pixel art (20 sprites).
- [ ] Em mundo novo, confira que todos os produtos e máquinas liberam nos dias previstos, que os bloqueados não entram na fila por clique direito/Shift, que não há bloqueio circular de materiais, e que saves antigos mantêm estoque e máquinas.
- [ ] Teste as duas receitas de cada máquina nova, inserção automática, energia local/rede, buffers cheios, cancelamento, rotação e restauração de saves.
- [ ] Compare velocidades das esteiras e confira a estação sem kits, sem energia, com máquina cheia de HP, danificada e fora do alcance.
- [ ] Confira clique em cada melhoria, clique fora dos cartões e botão de novas opções; verifique a UI em diferentes proporções de tela. Confira feedback de produção sem novos objetos persistentes.
- Referências de design: https://wiki.factorio.com/Research ; https://wiki.factorio.com/Assembling_machine_1 ; https://wiki.factorio.com/Chemical_plant ; https://wiki.factorio.com/Foundry .

- Progressão industrial: modos avançados respeitam o dia de liberação; saves anteriores preservam as receitas das máquinas antigas. A estação de manutenção trabalha durante 2 s com energia e só consome o kit ao completar um reparo. O clique de escolha diária fica bloqueado para ataques até soltar o botão.

## Pesquisa por escolha diária — revisão que substitui desbloqueios por dia fixo

- A cada escolha diária aparecem até duas tecnologias elegíveis e pelo menos um bônus de desempenho; quando só houver uma tecnologia elegível, os outros cartões são bônus. Escolher um bônus NÃO libera receitas. Pesquisas são únicas e exigem pré-requisitos. Os cartões listam os produtos e construções liberados. As receitas bloqueadas ficam invisíveis até a pesquisa correspondente; famílias vazias não aparecem na grade.
- 20 pacotes de pesquisa: Mineração e fundição; Mecânica e compactação; Cerâmica e vidro; Automação básica; Siderurgia e estruturas; Logística rápida; Rede elétrica; Eletrônica básica; Polímeros e química; Eletrotécnica; Óptica e sensores; Energia solar; Computação; Automação de precisão; Eletrônica avançada; Materiais de alto desempenho; Processamento avançado; Módulos industriais; Logística expressa e montagem rápida; Computação de alta capacidade.
- Oito novas construções: Indústria química, Oficina de cabos, Montadora avançada, Fábrica de módulos, Prensa de estruturas leves, Laboratório avançado, Montadora de alto rendimento, Esteira expressa. Doze materiais novos, incluindo plástico, borracha, cabos isolados, circuito avançado, motor elétrico, módulos, estrutura leve, dissipador e unidades de processamento. A montadora de alto rendimento usa módulos no custo, opera 1,8x mais rápido e possui eficiência térmica 1,5x; a esteira expressa opera 3x a velocidade base. São receitas abstratas de jogo, não processos químicos reais.
- Saves novos persistem as tecnologias escolhidas; saves anteriores preservam os produtos já liberados pelo dia original. Pacotes totalmente cobertos são migrados quando os pré-requisitos também estiverem completos.
- [ ] Dia 2: escolha um bônus, confirme que nenhuma receita nova foi liberada; em outro mundo, escolha Mineração, confirme somente as receitas desse pacote. Teste escolha, reroll, save e reload, pré-requisitos, ausência de pesquisa repetida e desbloqueios industriais.
- [ ] Teste cadeia de plástico/cabos → circuitos avançados/motores → módulos/unidades de processamento → logística expressa e montadora de alto rendimento. Compare as taxas e verifique o consumo de combustível, kits, saídas e ícones.
- Referências de design: https://wiki.factorio.com/Technologies ; https://wiki.factorio.com/Chemical_plant ; https://wiki.factorio.com/Upgrade_planner ; https://wiki.factorio.com/Foundry .

- Mineração escolhida como pesquisa habilita a geração de novas jazidas e prospecção; passar de dia sem pesquisá-la não habilita. Receitas alternativas da montadora de alto rendimento exigem Logística expressa, além de Eletrônica avançada. A análise estática das 98 receitas e dos 20 pacotes não encontrou dependências cíclicas nem ingredientes indisponíveis para a pesquisa correspondente.

- [ ] Em mundo novo, verifique que somente receitas desbloqueadas aparecem nas abas de crafting; famílias vazias somem, linhas se compactam e rolagem acompanha a quantidade visível. Selecione uma pesquisa diária, reabra o inventário e confira os novos itens. Receitas já liberadas sem ingredientes continuam visíveis e escurecidas. Confira também após salvar e recarregar.

## Perfis de ilha, economia e limpeza de dados

- Conquistas e marcos de produção não concedem moedas. As moedas já salvas permanecem; não há desconto retroativo. Venda de itens permanece como fonte de renda.
- Equilibrado: geração 1x, 8 vagas iniciais, 150 blocos por jazida, peso padrão de jazidas. Florestal: geração 1,25x, 12 vagas, 105 blocos por jazida. Rochoso: geração 0,8x, 8 vagas, 225 blocos por jazida, peso de sorteio 2,5x e garantia de jazida após duas gerações comuns (quando há espaço e menos de três jazidas naturais). A expansão e melhorias continuam somando capacidade.
- Economia: Livre, Clássico e Industrial nas caixas originais. Industrial começa em 20 moedas, cresce 65% ao dia até 1500 e depois soma 750/dia até 3000, passando a somar 1500/dia. Clássico mantém seus parâmetros anteriores; Livre não cobra imposto. Arredondamento em múltiplos de cinco e desconto de melhorias mantidos.
- Passe o mouse sobre opções habilitadas para conferir os bônus/penalidades. Opções de ilha bloqueadas não mostram pop-up e mantêm a indicação de conquista exigida.
- Configurações → Dados → Apagar todos os dados exige confirmação e está disponível no menu inicial. Remove quatro mundos, respectivos .bak/.tmp, perfil de carreira e cópias. Preferências de vídeo, áudio e controles permanecem. Falha parcial é informada. A partir da pausa, retorne ao menu inicial para evitar recriação acidental do save.
- [ ] Compare o mesmo seed nos três perfis: distribuição inicial, intervalo de geração, capacidade, frequência de jazidas e reservas; teste prospecção e persistência. As reservas antigas já existentes não são reduzidas.
- [ ] Compare impostos nos três modos, inclusive após os limites de crescimento e descontos. Confira que Industrial é sempre superior ao Clássico com o mesmo nível de desconto.
- [ ] Confirme ausência de moedas ao alcançar conquistas/marcos. Cancele uma limpeza total, depois confirme em cópias de teste e verifique slots, backups, perfil, desbloqueios e configurações após reiniciar.

- [ ] Complete uma conquista inédita: confira o cartão animado no canto superior direito, com nome e descrição, por 4,5 s. Complete duas no mesmo intervalo e confirme a exibição sequencial, sem moedas. Pause durante a notificação e retome; conquistas já registradas não devem reaparecer ao carregar o save.

- [ ] Na criação de mundo, confira que só existem os botões Começar e Voltar abaixo do campo de seed. Deixe-o vazio para gerar a seed ao começar ou informe um número para reproduzir o arquipélago.

- [ ] Após uma derrota, confira que aparecem apenas Novo mundo e Menu inicial. Novo mundo abre a criação normal no slot derrotado, com seed opcional, ilha e economia; Voltar retorna à derrota sem criar nenhum save. Começar com campo vazio gera seed automaticamente; com número digitado usa o número informado. Nenhum outro slot deve ser sobrescrito.

## Pesquisa Módulos e chave de melhoria
- Pesquisa diária Módulos exige Eletrônica básica e Siderurgia; desbloqueia a chave, três módulos e fábrica de módulos. A fábrica tem três modos de produção. A chave é reutilizável, selecionável na hotbar ou com duplo clique no inventário. Direito em construção compatível abre somente os três slots, esquerdo instala 1 do estoque, direito retira 1. Esc/Q/fechar retornam à partida; Esc no mundo guarda a chave.
- Capacidade +25% por módulo no limite de pilhas de entradas/saídas/combustível; gerador +1 consumidor. Velocidade +15% e eficiência térmica +15% por módulo. Limites de 1 a 3 por categoria, dependentes da máquina; slots incompatíveis aparecem desabilitados. Não remova capacidade se houver pilhas acima do novo limite. A instalação não usa atalhos U/I. A desmontagem devolve os módulos reais; melhorias antigas preservadas e reembolsadas pelos custos originais.
- [ ] Pesquise Módulos, fabrique os quatro itens e teste o painel, seleção da chave, instalação, remoção, estoque cheio, máquina incompatível, distância, desmontagem, pausa e save/reload. Compare velocidade, duração do combustível e capacidade; verifique pilhas aumentadas, transferência ao inventário e remoção bloqueada com excedentes.

- A chave também pode ser retirada com clique direito no inventário e usada com clique direito fora do painel sobre uma construção. O equipamento continua sendo referência ao item no estoque, sem consumir a ferramenta. A seleção de hotbar nunca desequipa a chave recém-fixada.

## Módulos por nível e fabricação encadeada
- Um módulo por slot compatível; níveis I/II/III/IV dão +25/+50/+75/+100%. Módulos II com Módulos + Automação de precisão, III com Eletrônica avançada, IV com Processamento avançado. Cada nível consome um módulo anterior. Clique esquerdo instala o melhor disponível ou substitui por nível maior, devolvendo o antigo; direito remove. Saves anteriores convertem contagens 1–3 em níveis equivalentes, sem duplicar itens. Fábrica de módulos seleciona receitas avançando por clique entre modos pesquisados.
- Receitas de variantes superiores exigem uma unidade do equipamento predecessor (esteiras, montadoras, laboratórios, integrador e estruturas). Dependências são planejadas antes de remover estoque; recursos existentes são reservados, sobras de lotes reaproveitadas, subreceitas executadas antes do produto. Cada pedido tem estoque privado; cancelar qualquer etapa cancela o pedido inteiro e devolve insumos não consumidos e resultados concluídos. Salva a fila e o estoque reservado. Excedente é devolvido ao mundo se inventário cheio. Limite de 999 lotes por pedido e 2048 etapas para proteção de desempenho.
- [ ] Teste pedido de esteira rápida sem esteira básica, módulo IV com e sem níveis anteriores, pedidos múltiplos, rendimentos de duas unidades, estoque misto, cancelamento no início/meio/fim, inventário cheio e carregar save com fila em andamento. Teste máquinas compatíveis, troca de módulos, remoção com estoque acima do limite, demolição e migração de saves.

- A contagem de lotes disponíveis é armazenada em cache até o estoque ou as pesquisas mudarem. Cartões industriais exibem os níveis adicionais de módulos quando a pesquisa Módulos já foi escolhida. As alternativas de receita são tentadas em ordem de catálogo; o planejador não realiza otimização global de todas as combinações possíveis.

## Progressão e economia — revisão de dezembro
- Novos mundos: 6 troncos e 4 pedras, dias de 180 s, colhedora/pedreira disponíveis desde a oficina inicial; custo reduzido e replantio em 20 s. Esteiras e junções passivas, sem combustível por célula; nível de velocidade ainda aplicável. Saves existentes devolvem combustível armazenado e módulo de eficiência das esteiras na migração.
- Clássico: crescimento inicial 18%, Industrial: 30%, com incrementos tardios menores. Modos Livre/Clássico/Industrial preservados. Mineração, Mecânica, Automação básica e Rede elétrica têm prioridade de oferta diária, não desbloqueio automático. Demais escolhas permanecem disponíveis.
- Indústria elétrica: forno elétrico 2x, prensa industrial 1,5x e rendimento 3/2; ambos exigem energia da rede. Engrenagem reforçada e barramento industrial entram no custo; podem ser fabricados manualmente. Produção de infraestrutura: montadora logística fabrica esteiras, curvas, kits e pontes, usando as mesmas receitas manuais e tempos industriais mais curtos. Nenhum rendimento industrial melhorado é copiado para crafting manual.
- Corrigidos preços de vários intermediários de margem bruta nula/negativa; os produtos de infraestrutura são bens de investimento e podem ter preço de revenda inferior ao insumo. Taxa exibida na máquina incorpora velocidade local e melhoria diária.
- [ ] Começar em cada ilha e modo, alcançar serraria e primeira linha automatizada, comparar taxas, validar economia após 5/10/20 dias. Conferir migração de esteiras, carga elétrica dos novos equipamentos, rendimento de prensa e fabricação automática de construções. Testar transportar, depositar, fabricar e construir os itens produzidos pela montadora logística.

- A montadora logística também fabrica esteiras rápidas e expressas após as pesquisas correspondentes. A eficiência de máquinas elétricas reduz a frequência de solicitações à rede por créditos limitados de trabalho; nenhuma máquina produz indefinidamente sem energia. O HUD mostra a próxima meta e o próximo imposto apenas ao passar o mouse. Testar com gerador limitado, módulos de eficiência e apagão.

- [ ] Substituição direta: posicione esteira rápida sobre comum, expressa sobre rápida, forno sobre fundição, prensa industrial sobre prensa ou montadora/laboratório avançados sobre predecessores. Confirme orientação, itens em trânsito, buffers, módulos, combustível devolvido se incompatível e construção antiga devolvida como item. O ciclo atual de fabricação reinicia sem consumir ingredientes. Não deve aceitar máquina de tamanho/tipo incompatível.

- Engrenagem reforçada é produzida na metalúrgica e barramento na caldeiraria após Indústria elétrica, sem exigir construção prévia das máquinas elétricas. Testar os modos adicionais nas duas máquinas.


## Atualização: recursos naturais, economia e escolhas diárias
- Dias de 120 s; Leve (antigo Livre), Clássico e Industrial cobram impostos mais exigentes. Base/fator: 5/1,20; 15/1,42; 25/1,60. Saves de dias mais longos limitam o relógio a 120 s.
- Árvores replantadas e jazidas prospectadas não ocupam vagas de geração natural, inclusive depois de desmontagem e restauração do save.
- Cartões de pesquisa exibem até três destaques e um resumo; a oferta prioriza os gargalos tecnológicos.
- [ ] Testar o limite natural antes/depois de destruir replantadora e salvar/recarregar; verificar imposto nos três modos e cartões de pesquisa.

## Fauna e agricultura
- [ ] Pesquisar Animais: vaca, galinha, porco, macaco e banana passam a surgir. Recrutar com banana, inserir na cabana; conferir 3 ajudantes, limite, fome, buffer cheio e save.
- [ ] Mais plantas e Mais minérios: cenoura, trigo, algodão e minério superficial de ferro/cobre/carvão; minério pequeno entrega minério direto.
- [ ] Testar alcance de 4 × 4 tiles, transferência a depósitos/máquinas, ferramenta, treino e cabanas próximas.
- [ ] Plantações usam uma unidade de cultivo e devolvem três; cozinha e tecelagem possuem receitas selecionáveis; curral usa um animal domesticado por clique direito + trigo após Criação de animais. Testar leite, ovos, penas, carne, ração e venda.

- As vagas da fauna, plantas e minérios de superfície são reservadas para essas espécies. Pequenos galhos e pedras garantem trabalho básico sem ferramentas. Treinamento logístico permite reabastecimento de comida pela própria saída ou depósitos com exportação habilitada, respeitando reserva e filtro.
- [ ] Testar as quatro células por eixo nos dois alinhamentos da construção; verificar o desbloqueio de Animais na segunda oferta do dia 2, e a persistência da rotação de espécies.

## Especializações, conquistas e escolhas diárias
- Catálogo com 179 conquistas, preservando as nove originais. Menu paginado em dez cartões; perfil permanente, objetivos por produção, pesquisa, venda, modo econômico, construções e combinações.
- 20 melhorias de especialização (até três níveis cada), anexadas após os IDs antigos. Duas ofertas de tecnologia favorecem ramos distintos; oferta contextual mantém mineração disponível nos dias-chave. Especializações não exigem atalhos.
- [ ] Testar diferentes seeds, animais antes de mineração, agricultura, mineração, logística, indústria; verificar que não surgem melhorias bloqueadas; salvar e recarregar uma escolha antiga e uma nova.
- [ ] Conferir bônus de venda: vender 50 individualmente ou em lote deve gerar o mesmo valor, inclusive depois de salvar. Conferir cada bônus de velocidade, alimentação, capacidade e produção.
- [ ] Abrir todas as páginas de conquistas, testar os modos de economia e a persistência; concluir várias conquistas simultaneamente, sem fila longa.
- [ ] Comparar lucro líquido e capacidade produtiva por dia em cada ramo; valores ainda experimentais. A animação de lote é contextual, sem alteração de câmera. Áudio, receitas alternativas e cenário de vitória são propostas documentadas para outra revisão.

## Arquipélago por bioma e conquistas (2026-12-02)
- Ilha inicial mista; quatro biomas especializados nas compradas, determinados pela seed sem alterar o formato do terreno. As quatro vizinhas iniciais têm tipos diferentes. Ilhas sem pontes também geram recursos.
- Cada ilha tem uma instância dedicada de obj_spawner, contagem e relógio próprios. Clássico/Industrial começam com quatro vagas; Leve com seis. Abundância dá +2 vagas a cada ilha. Jazidas custam duas vagas; recursos artificiais não ocupam vagas. Geração natural restrita ao bioma e à pesquisa. Saves antigos conservam recursos, inclusive excedentes ou recursos de outro bioma já presentes, e migram o relógio anterior para a ilha inicial.
- 161 conquistas (75 novas). Títulos escalonados em romanos, descrições com quantidades legíveis; nenhuma conquista de quantidade de um produto individual reintroduzida. Eventos de execução e estado de infraestrutura, além de desafios de conclusão.
- [ ] Comprar ilhas sem ponte, verificar spawners independentes e capacidade antes/depois de Abundância; preservar saldo e recursos ao salvar/carregar.
- [ ] Verificar todos os biomas antes/depois da pesquisa; preencher a última vaga, esgotar jazidas e confirmar geração futura sem sobrelotação.
- [ ] Verificar mapa colorido, labels, migração dos saves antigos e conquistas em ações reais, sem reintroduzir spam de notificações.
- Verificação nesta revisão: 500 seeds / 7500 setores, 24 arranjos de biomas; modelo de limites local com 330876 combinações. Conferência de chaves, títulos, referências de eventos e delimitadores. Não substitui compilação ou playtest.

## Revisão pontual de polimento
- Culling conservador em Draw: margem de 256 px nas estruturas e 96 nos recursos; não desativa instâncias nem altera produção. Reutiliza consultas de inspeção e proximidade, calcula portas somente sob cursor.
- Fauna: relógio de animação separado da idade de aparecimento; movimento reduzido elimina piscadas, deslocamento de ajudantes, deslizamento de notificações e partículas adicionais, preservando indicadores informativos.
- Ajustes de transparência do preview, alinhamento de botões, texto do HUD, dimensões dos marcadores de pontes, feedback de manutenção e estados de cabanas/currais.
- Receitas manuais alternativas agora respeitam os mesmos requisitos de melhoria e pesquisa da variante industrial; índices preservados. Nenhum preço, rendimento, imposto, mapa, conquista ou duração de dia foi modificado.
- Verificações executadas: test_archipelago.js (500 seeds, 7500 setores), test_crafting.js (381 combinações), 287 recursos registrados sem ausências/duplicatas, 142 tipos de sprite de item, 12 frames de fauna com camadas e chaves correspondentes, 24 combinações do filtro de receitas alternativas. Testes JS executados por adaptação dos scripts existentes e fonte remota; não são testes do runtime GML.
- [ ] Compilar e testar com efeitos ligados/reduzidos, diferentes zooms e resoluções, save antigo e escolha diária pendente; medir FPS no GameMaker. Não há benchmark medido nesta revisão.

## Atlas de vida e terreno
- 20 variantes de chão (5 famílias de 4), 64x64, seleção visual determinística; grama original permanece na maior parte da ilha mista. O chão conserva máscara, frame de save e terreno lógico.
- 36 células de animação (9 famílias de 4), 32x32: engrenagem, pistão, chama, lançadeira, scanner, folha, irrigação, fumaça e brilho. Mantém os sprites originais e as animações de fauna anteriores. Efeitos de máquinas acompanham visual_work; efeitos naturais são espaçados e desativados em movimento reduzido.
- Arte baseada nas paletas dos geradores já presentes em tools; as pranchas conceituais não foram importadas diretamente. Verificar em runtime enquadramento de cada sobreposição e contraste entre tiles adjacentes. Nenhuma alteração de economia, recursos ou colisões.

## Correção de terreno e resolução
- Recupera a grama original como base de todos os biomas. Atlas transparente com 20 ornamentos desenhados por formas intencionais, com manchas discretas, variação e contornos internos, em vez de ruído de fundo. Referências: https://www.slynyrd.com/blog/2019/8/27/pixelblog-20-top-down-tiles ; https://lospec.com/pixel-art-tutorials/tags/grass ; https://docs.lunarpaper.com/pixel-art/guides/tileset/ . Nenhum sprite externo copiado.
- Sincronização da application_surface após Create e a cada Step somente quando necessário; dimensões do viewport independentes de alterações na proporção; display_reset antes de redimensionar. Room1 começa com dimensões base coerentes. Referências: https://manual.gamemaker.io/monthly/en/GameMaker_Language/GML_Reference/Drawing/Surfaces/surface_resize.htm e https://gamemaker.io/en/blog/the-basics-of-scaling-the-game-view .
- Seletor de receitas mostra Receita: ou Trocar: em vez do símbolo > isolado.
- [ ] Entrar em mundo novo e salvo, em janela e tela cheia, sem alternar modo; testar 1366x768, 1920x1080, 2560x1440 e ultrawide. Conferir terreno no zoom de partida; original permanece intacto.

## Reversão visual do terreno
Restaurados o evento Create, os metadados e a renderização original dos quatro frames de grama, inclusive a coloração por bioma anterior aos atlas. Removidos o atlas de terreno e seu registro. Atlas de animações, seletor de receitas e sincronização gráfica preservados. Não altera saves ou geração de recursos.

## Desbloqueios de perfil
- Contagem de conquistas válidas do catálogo; início equilibrado/misto livre, florestal/floresta 10, rochoso/mineral 25, fértil/plantas 50, fauna 75, terras altas 100. As ilhas adquiridas anteriormente continuam possuídas. O preço e adjacência ainda são exigidos para comprar novas ilhas.
- 19 cartas existentes condicionadas a 18 conquistas: spec_eff_wood <- planted; spec_market_wood <- market_wood_100; spec_eff_mineral <- deposit_exhausted; spec_market_mineral <- market_mineral_100; spec_market_farm <- market_farm_100; spec_eff_fauna <- helper_food; spec_market_fauna <- market_fauna_100; spec_eff_industry <- grid_first; spec_market_industry <- market_industry_100; spec_storage <- reserve_export; spec_export <- automation; spec_maintenance <- station_repair; recycling <- research_mechanics; ore_sort <- market_mineral_100; crop_rotation <- crop_diversity; worker_roles <- helper_gather; worker_repair <- helper_transport; demand_routes <- filter_route; bulk_transfer <- direct_transfer. Não modifica os índices ou valores. As cartas já ofertadas em saves antigos são preservadas, assim como upgrades já selecionados. Novos sorteios respeitam o perfil e requisitos da partida. Tecnologias e bônus básicos continuam livres para não bloquear a progressão.
- [ ] Testar perfil novo, limites de cada tipo, perfil antigo, carregamento de ilhas já adquiridas e cartas pendentes; observar desbloqueios no menu de conquistas e no mapa.

- Jazidas naturais só são elegíveis com quatro vagas livres antes da geração (duas consumidas, duas livres depois). A garantia de jazida aguarda essa condição sem impedir recursos comuns; a criação direta também verifica o limite. Jazidas existentes e artificiais não são removidas.
