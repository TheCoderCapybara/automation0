# Automation0 — expansão industrial / roteiro de teste

Versão de desenvolvimento, sem encerramento após o supercomputador. A falha fiscal continua encerrando a partida. Cada um dos quatro mundos tem save independente; o perfil de carreira é compartilhado e separado dos mundos.

## Executar

1. Atualize a branch ux-hotbar-review (git switch ux-hotbar-review; git pull origin ux-hotbar-review) e abra Automation0.yyp no GameMaker.
2. Compile e execute pelo IDE. Para um diagnóstico estático adicional, rode python tools/validate_project.py na raiz do projeto.
3. Faça backup dos arquivos de save antes de testar uma versão nova. O save legado (save.json) aparece no slot 1. Crie um mundo em outro slot e confirme que o slot 1 permanece intacto.

## Controles

| Ação | Controle |
|---|---|
| Inventário | Botão no HUD ou Q (configurável) |
| Hotbar | Clique no slot ou teclas 1–0; clique direito limpa o atalho |
| Fixar construção na hotbar | Com inventário aberto, selecione a construção e clique no slot da barra, ou passe o cursor sobre o item e pressione 1–0 |
| Construir esteiras em sequência | Mantenha o clique esquerdo durante o posicionamento |
| Atacar / colocar | Clique esquerdo |
| Abrir máquina / cancelar construção | Clique direito |
| Posicionar estrutura | Duplo clique sobre o item no inventário |
| Girar estrutura | R |
| Reparar com uma pedra | H (sobre a estrutura) |
| Comprar lote adjacente | Botão de terreno no HUD (ou B), depois clique na água adjacente |
| Entregar contrato opcional | Botão de entrega no HUD |
| Estatísticas | Botão no HUD |
| Rede elétrica | Botão no HUD; abre também ao acessar um nó elétrico |
| Diagnóstico das máquinas | Botão no HUD |
| Minimapa | Botão no HUD |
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

- [ ] No menu inicial, abra Conquistas. Confira as dez condições, estados bloqueado/desbloqueado, total e recorde clássico. Volte por botão e Esc.
- [ ] Desbloqueie uma conquista em uma partida e volte ao menu; ela deve persistir depois de reiniciar o jogo e de criar outro mundo.
- [ ] Revise menu inicial, pausa, novo jogo, fim de jogo, configurações, lista de resoluções e confirmação de saída. Verifique títulos, legendas dos modos e botões sem sobreposição.
- [ ] Em 1280x720, 1366x768, 1920x1080, 1024x768 e ultrawide, verifique HUD, hotbar, inventário, venda, tooltips, fila e painéis laterais. Teste também redimensionar a janela.
- [ ] Teste quantidades de 1, 99, 999 e valores maiores nos slots de entrada, saída, combustível, inventário, fila e hotbar; os números devem permanecer dentro do slot.
- [ ] Confira nomes e descrições longos, filtros, receitas com cinco ingredientes, custos de módulos, notificações e catálogo com pesquisa/objetivos fechados.
- [ ] Monte máquinas de 32 e 64 px encostadas; veja barras de vida, construção, setas ao passar o cursor e mercadorias sobre esteiras. O restante das setas deve permanecer oculto até inspeção.
- [ ] Verifique os cinco sentidos de corrida do personagem e os frames de rotação das máquinas, com atenção ao canal alfa e às bordas dos sprites.
- [ ] Confira o minimapa junto às estatísticas e o modo de compra de terreno; teste cliques próximos ao HUD.
- [ ] Execute `python tools/validate_project.py`: além das dimensões dos PNGs, o validador confere limites das máscaras e origens.

Inspeção desta revisão: 79 recursos de sprite (metadados e primeiro frame de cada recurso); correção da máscara da árvore, dos encaixes de textos e de sobreposições de interface e indicadores. Os demais frames, a composição em movimento e a compilação ainda precisam ser testados no GameMaker.

## Prioridade — revisão de interface e compilação

- [ ] Compile primeiro: confira que o evento Step de obj_game não apresenta os erros unexpected symbol "}" e malformed assignment.
- [ ] Clique em cada um dos onze botões do HUD; verifique alternância dos painéis, compra de terreno, entrega e troca de contrato.
- [ ] Confirme exclusividade entre pesquisa, catálogo e marcos; teste Esc para fechar painéis.
- [ ] Fixe uma construção em cada posição da hotbar, inclusive 0; selecione por mouse e teclado e limpe com botão direito.
- [ ] Confirme que fixar um atalho não consome itens, que a quantidade acompanha o inventário e que selecionar um item sem estoque não cria estruturas.
- [ ] Teste cliques no HUD e na hotbar sobre objetos do mundo: não devem atacar ou construir inadvertidamente.
- [ ] Posicione uma sequência de esteiras mantendo o clique pressionado; teste bloqueios, falta de estoque e cancelamento.
- [ ] Abra uma máquina elétrica e confira a abertura automática da visualização da rede.
- [ ] Teste hotbar durante a escolha diária de melhorias, resoluções diferentes e save/reload; registre qualquer conflito ou perda de configuração.

Status: revisão estática; compilação e testes no GameMaker pendentes.

## Progressão sugerida

- **Início:** colher troncos/pedras, vender recursos, fabricar serraria, depósito e replantadora. Observe a primeira recompensa por produzir tábuas. Reserve moedas para o imposto.
- **Mineração:** a partir do dia 2, procure jazidas. Triture os blocos; funda minério de ferro/cobre e selecione o modo de placas/fios na prensa. A caixa de venda pode receber carga por uma entrada direcional.
- **Automação:** colhedora próxima a árvores, pedreira próxima a rochas, carvoaria para carvão vegetal, depósitos com exportação ligada e filtros de divisor. Use um gerador e postes para alimentar máquinas sem abastecer cada uma manualmente. Um gerador atende até quatro consumidores simultaneamente.
- **Computação:** fábrica de componentes, montadora de motores/circuitos, laboratório de processadores e integrador de servidores/supercomputadores. Continue a produzir, vender e ampliar a ilha após produzir o primeiro supercomputador.
- **Carreira:** conquistas ficam em automation_profile.json mesmo após perder um mundo. Complete cinco dias para desbloquear a abertura florestal; produza ferro para desbloquear a abertura rochosa. São alternativas de distribuição, sem bônus permanentes de poder.

## Checklist de integração no GameMaker

- [ ] Compile sem erros de recurso ou GML.
- [ ] Inicie três seeds diferentes. Confira a ilha conectada, a caixa de venda, os recursos iniciais e o acesso ao terreno.
- [ ] Colha recursos e pague o imposto do primeiro dia. No próximo dia, confirme que o relógio congela na escolha das melhorias; escolha uma, salve e recarregue.
- [ ] Faça reroll, confirme o custo e a impossibilidade de repetir no mesmo dia; saia e continue para conferir a persistência.
- [ ] Fabrique um lote de construções, cancele parte da fila e compare os materiais antes/depois. Teste com inventário cheio, incluindo itens devolvidos ao chão.
- [ ] Confirme que posicionar e cancelar estruturas não provoca ataques acidentais. Gire e repare uma máquina já colocada.
- [ ] Replantadora: espere o crescimento, confira centralização, colha e verifique o novo ciclo. Não deve consumir vaga de recurso natural.
- [ ] Teste colhedora/pedreira com recurso ausente, saída cheia, combustível vazio e dois coletores próximos ao mesmo recurso. Nenhum item deve duplicar.
- [ ] Verifique as três espécies de jazida e o desbloqueio a partir do dia 2. O tipo bruto não deve ser revelado pelo sprite.
- [ ] Monte uma linha extrator > esteira > triturador > esteira > depósito. Teste curvas, divisor, unificador, filtro e bloqueio quando o destino estiver cheio.
- [ ] Ligue/desligue a exportação do depósito. Direcione a saída para a caixa de venda e compare unidades, moedas e estatísticas.
- [ ] Teste prensa, montadora e integrador nos dois modos. Mudar o modo deve interromper somente a receita corrente, sem perder materiais.
- [ ] Alimente um gerador com carvão. Confirme rede com um, quatro e cinco consumidores, combustível alternativo local, rede desligada, destruição de poste e conexão de um segundo gerador.
- [ ] Compre lotes adjacentes; verifique preço, limite de recursos, ausência de sobreposição, minimapa e save.
- [ ] Salve com itens em transporte, produção parcial e máquinas abastecidas. Reabra e compare a quantidade total de itens, orientações e progresso.
- [ ] Produza um supercomputador: o mundo deve continuar. Verifique os marcos e o perfil de carreira após perder ou iniciar outro mundo.
- [ ] Examine os sprites no mundo e no inventário; rotacione as máquinas, curvas e junções em todas as direções.

## Limites conhecidos desta entrega

- A ilha é expansível dentro dos limites da sala atual; ainda não há geração infinita ou biomas completos.
- O diagnóstico visual é uma estimativa de estado local, não um simulador de gargalos ou medidor elétrico preciso.
- A rede opera com quatro consumidores por gerador por frame; a alocação depende da ordem dos eventos e ainda pode receber um escalonador mais justo.
- Filas legadas sem o custo reservado usam a receita atual no cancelamento; filas novas guardam o custo original.
- As mudanças passaram por inspeção estática e verificação de referências. Compilação, testes de jogabilidade, economia de longo prazo e validação de FPS ainda exigem o runtime do GameMaker.


## Segunda expansão — pesquisa e produção em escala

### Conteúdo

- Seis programas de pesquisa, dez fases de material em cada, com níveis repetíveis depois do núcleo de dados.
- Quatro novas máquinas de materiais e computação: forno cerâmico, usinadora, fotolitografia e centro de dados; oito produtos adicionais.
- Painel solar e acumulador; a rede usa sol, armazenamento e combustível nessa ordem. Apenas excedente solar carrega os acumuladores.
- Módulos locais de velocidade e eficiência, até doze níveis de cada. Eficiência local prolonga combustível próprio; não diminui a demanda da rede.
- Estoques de reserva configuráveis em depósitos e cópia de configuração entre máquinas iguais.
- Dezenove marcos industriais, três propostas diárias de contrato, catálogo de receitas e modos econômicos Clássico, Industrial e Livre. O recorde de dias considera somente o Clássico.
- Prospecção profunda: após pesquisa de mineração N2, renova a reserva de um extrator esgotado mediante engrenagens, cerâmica e moedas. Preserva o minério conhecido; saves antigos sem essa informação sorteiam novamente.

### Novos controles

| Ação | Controle |
|---|---|
| Trocar proposta de contrato | Botão no HUD |
| Programas industriais | Botão de pesquisa no HUD |
| Selecionar programa / página | PgUp / PgDn |
| Entregar material do inventário | K, com painel de pesquisa aberto |
| Vincular/desvincular caixa ao programa selecionado | Y sobre a caixa, com painel de pesquisa aberto |
| Catálogo de receitas | Botão no HUD |
| Lista de marcos | Botão no HUD |
| Módulo de velocidade / eficiência | U / I sobre máquina ao alcance |
| Ver custos dos módulos | Diagnóstico no HUD e cursor sobre máquina |
| Copiar / aplicar configuração | C / V sobre estruturas iguais ao alcance |
| Renovar jazida esgotada | P sobre extrator ao alcance, com inventário fechado |

Caixas vinculadas aceitam apenas o material da fase corrente. Entregas manuais e automáticas usam a mesma regra; desvincule para voltar à venda. A reserva do depósito vale para cada tipo de item.

### Testes adicionais

- [ ] Faça pesquisa parcial com K e com caixa vinculada; ao concluir uma fase, o excedente deve ficar no inventário/esteira.
- [ ] Teste as seis pesquisas e confirme que os bônus acumulam com as melhorias diárias.
- [ ] Fabrique as quatro máquinas novas; alterne receitas, compare custos do catálogo e chegue ao núcleo de dados.
- [ ] Instale módulos, compare duração de combustível e produção, salve/recarregue, desmonte e confira devolução de materiais.
- [ ] Configure depósito com reserva, filtro e exportação. Verifique retirada por esteira e máquina direta; copie configuração sem duplicar itens.
- [ ] Ligue painel solar a uma rede; teste excedente, acumulador, noite e fallback para gerador; confira conservação de carga.
- [ ] Escolha cada modo econômico em mundo novo; carregue save antigo (deve permanecer Clássico).
- [ ] Teste prospecção em extrator vazio com e sem requisitos; verifique que não cria duas jazidas nem revela o minério pelo sprite.
- [ ] Complete um marco e um contrato, confirme recompensa única e transição de dia após a produção.

### Referências de design

- Factorio, Friday Facts #376: https://www.factorio.com/blog/post/fff-376 — pesquisas continuadas e produtividade.
- Shapez 2, milestones: https://shapez2.wiki.gg/wiki/Milestones — objetivos de volume e progressão legível.
- Discussão de Forager: https://www.reddit.com/r/Forager/comments/1ejakz6 — evitar espera como única forma de prolongar o jogo.
- Discussão de Factorio: https://www.reddit.com/r/factorio/comments/1y5704k/beacons_in_late_game/ — melhoria de capacidade.
- Os sprites são gerados no próprio repositório, não extraídos desses jogos.
