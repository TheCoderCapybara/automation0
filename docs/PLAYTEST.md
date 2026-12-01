# Automation0 — expansão industrial / roteiro de teste

Versão de desenvolvimento, sem encerramento após o supercomputador. A falha fiscal continua encerrando a partida. O save da partida e o perfil de carreira são arquivos separados.

## Executar

1. Atualize a branch main (git pull origin main) e abra Automation0.yyp no GameMaker.
2. Compile e execute pelo IDE. Para um diagnóstico estático adicional, rode python tools/validate_project.py na raiz do projeto.
3. Faça backup do seu save antes de testar uma versão nova. Crie primeiro um mundo novo; depois teste o carregamento de um save existente.

## Controles

| Ação | Controle |
|---|---|
| Inventário | Q (configurável) |
| Atacar / colocar | Clique esquerdo |
| Abrir máquina / cancelar construção | Clique direito |
| Posicionar estrutura | Duplo clique sobre o item no inventário |
| Girar estrutura | R |
| Reparar com uma pedra | H (sobre a estrutura) |
| Comprar lote adjacente | B, depois clique no terreno de água |
| Entregar contrato opcional | J |
| Estatísticas | F2 |
| Rede elétrica | F3 |
| Diagnóstico das máquinas | F4 |
| Minimapa | F5 |
| Zoom | Roda do mouse no mundo |
| Crafting | Clique esquerdo: 1; direito: 5; Shift + esquerdo: máximo |
| Cancelar pedido pendente | Clique direito no ícone da fila de crafting |
| Melhoria diária | 1, 2 ou 3; T para sortear novas opções (uma vez, com custo) |
| Pausar | Esc |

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
| Trocar proposta de contrato | N |
| Programas industriais | F6 |
| Selecionar programa / página | PgUp / PgDn |
| Entregar material do inventário | K, com F6 aberto |
| Vincular/desvincular caixa ao programa selecionado | Y sobre a caixa, com F6 aberto |
| Catálogo de receitas | F7 |
| Lista de marcos | F8 |
| Módulo de velocidade / eficiência | U / I sobre máquina ao alcance |
| Ver custos dos módulos | F4 e cursor sobre máquina |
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
