# Multiplayer testável — checkpoint 2026-12-03

## Retomada em 2026-12-04

O dono aprovou os testes do anfitrião, incluindo as interações compartilhadas que conseguiu testar, inventário, fabricação, fila e interface. O convidado apresentou desconexões recorrentes durante o playtest. A causa segue em aberto. A próxima rodada deve começar coletando o motivo da desconexão e reproduzindo-a antes de validar a estabilidade da sessão do convidado.

### Recursos, animação de destruição e relógio do anfitrião (2026-12-05) — ⛔ aguardando teste no GameMaker

- O convidado deixou de simular o mundo: o relógio, a energia, as metas, o imposto e a geração de recursos rodam só no anfitrião (`scr_lab_guest`).
- O estado do mundo passou a levar `clock` (dia, tempo, caixa do grupo, imposto), `spawned` (recursos novos) e `broken_total`; o servidor aceita esses campos opcionais.
- Os dois jogadores podem destruir árvores, pedras e recursos selvagens de plantas e minérios. Jazidas e animais ficam para a próxima etapa.
- Animação de destruição de 16 quadros em `obj_parent_breakable` (vale também no jogo solo). A réplica do convidado toca a mesma animação e some sem soltar itens.
- A escolha de upgrade do dia é uma votação do grupo: as mesmas cartas aparecem nas duas janelas, cada jogador clica em uma carta, o anfitrião soma os votos, aplica o vencedor (empate sorteia) e segue o jogo. Limite de 30 s; quem não votar abstém. O reroll fica desligado no cooperativo. Os níveis de melhoria e as tecnologias do anfitrião são copiados para o convidado.
- Venda manual: a caixa de venda abre como as demais construções (botão direito perto dela). Soltar o item da mão no espaço de venda vende a pilha; botão direito vende uma unidade. O dinheiro entra na caixa do grupo.
- A caixa de venda pode ser destruída pelos dois jogadores; a réplica some no convidado.
- Desempate da votação: vale o voto do anfitrião; só se ele não estiver entre os empatados (ou ninguém votar) há sorteio.
- Taxa de atualização: 60 trocas por segundo com o servidor local e 30 pelo túnel; o convidado suaviza o movimento dos itens soltos; as duas janelas desligam o vsync e fixam 60 quadros por segundo.
- Jazidas e animais (vaca, porco, galinha) podem ser destruídos pelos dois jogadores. A jazida solta um bloco a cada vida zerada, para quem deu o golpe, e some para os dois quando a reserva acaba. Extratores minerais e o macaco continuam fora do cooperativo.
- Itens soltos por um recurso quebrado são lançados para longe e voltam só para o inventário de quem deu o último golpe. Se o inventário estiver cheio, o item fica no chão para esse jogador.

Teste: quebre árvore, pedra, carvão, cobre e ferro nas duas janelas e confira que os itens vão só para quem quebrou. Venda itens na caixa nas duas janelas e veja o dinheiro igual nas duas telas. Deixe o dia virar (120 s) e vote nas cartas: com votos diferentes o anfitrião sorteia; sem voto, vale o limite de 30 s.

### Correções das desconexões do convidado (2026-12-04) — ⛔ aguardando teste no GameMaker

A causa não foi reproduzida em runtime. As correções atacam as duas hipóteses que o código sustenta; **só uma sessão real do convidado confirma se resolveu**.

- **Respostas acima de 64 KiB.** O GML recusa respostas maiores que 64 KiB (`scr_net.gml`, `receive`), e a resposta do relay agrupava até 16 eventos, cada um com o snapshot completo do mundo. Com 4 depósitos e 20 slots, um STATE tem cerca de 3,7 KB e um lote de 16 passa de 59 KB; um STATE no limite validado chega a 23 KB. Agora o relay substitui um STATE antigo ainda não entregue pelo mais novo (a entrega continua contígua, como o GML exige) e limita cada resposta a 16 eventos e 48 KiB.
- **Parada do anfitrião.** Antes, 64 entradas pendentes (cerca de 3,2 s a 20 Hz) fechavam o canal do anfitrião e, por consequência, o do convidado. Agora entradas de movimento puras substituem a anterior sob atraso, e só comandos ocupam a fila. A ociosidade subiu de 10 s para 20 s.
- **Motivo do fechamento.** O relay guarda o motivo (`fila_cheia`, `ocioso`, `sala_inativa`, `sessao_expirada`, `host_perdido`) e o devolve na chamada seguinte, por WebSocket e por HTTP. O cliente mostra o motivo na tela e escreve `A0 NET FALHA rota=... motivo=...` no Output.
- **Itens por padrão de nome.** O relay deixou de ter lista fixa de itens (`log`, `stone`, `plank`, `deposito`, `serraria`): valida só o formato do identificador. As listas de receitas e comandos do cliente para o anfitrião, os limites de mundo (32 depósitos, 4 nós) e o formato do snapshot continuam de laboratório.
- **Verificação.** 52 testes Node (4 novos e 2 ajustados aos novos limites) e `python tools/run_checks.py` passam. A edição do GML foi conferida só pelo verificador estático.

**Para o dono, na próxima rodada:** repita a sessão com o convidado. Se desconectar, copie as linhas `A0 NET FALHA` do Output das duas instâncias e a mensagem na tela. O `motivo` diz se foi `fila_cheia`, `ocioso`, `host_perdido`, resposta inválida ou socket fechado.


## Gates da integração atual

Os relatos anteriores de execução abaixo ficam como histórico. A confirmação dos gates usa evidência da branch `cooperativo-integracao`.

| Gate | Situação | Evidência ou responsável |
|---|---|---|
| P0 — Reconciliação | ✅ Local | Tag, bundle verificado, 19 arquivos de dados copiados e suíte local verde com 56 testes Node. Ver `INTEGRACAO_COOPERATIVA_CHECKPOINT.md`. |
| P1 — Compilação | ✅ Provado | Output do dono e repetição na IDE. Menu abriu, partida solo nova rodou mais de cinco minutos e o runner encerrou com código 0. |
| P2 — Base | ✅ Gate estático | Validador de projeto, análise GML e guard de sprites aprovados. Alterações implementadas, não testadas em runtime. |
| P3 — Relay e contas | ✅ Gate local | JWT sintético, bloqueio de auth dev fora do ambiente permitido, fuzz, 50 salas com 200 jogadores e SQL em PGlite. Serviços e tokens reais ficaram fora do teste. |
| P4 — Transporte | ✅ Provado | O dono confirmou 16 ecos e duas conexões WS no GameMaker Windows VM LTS 2026.1.1.30. WebSocket escolhido. Ver `GATE0_RESULTADO.md`. |
| P5 — Coop no jogo | Parcial | M1 e os cenários do M2 na arena e na Room1 aprovados pelo dono. Na Room1, o dono também aprovou coleta, crédito no inventário, fabricação, posicionamento e demolição do depósito com devolução única ao jogador do golpe final. M4–M6 pendentes. |
| P6 — Aceitação | ⛔ Pendente | Falta execução da fábrica compartilhada pelo dono e medição com quatro jogadores. |
| P7 — Build para o amigo | ⛔ Pendente | Falta o pacote da branch e a partida com o amigo. |

### Output do GameMaker para P1

Output enviado pelo dono em 2026-12-03. Windows VM, runtime LTS 2026.1.1.30 e IDE 2026.1.1.34 observada durante a repetição. Trecho arquivado com os caminhos de perfil e os argumentos privados omitidos:

```text
Found Project Format 2
Core Resources : Info - +++ GMSC serialisation:  SUCCESSFUL LOAD AND LINK TIME: 344.5625ms
Final Compile finished.
Igor complete.
[Run] Run game
Run_Start
Entering main loop.
###game_end###0
Runner.exe DONE (0)
Igor complete.
elapsed time 00:00:10.9242614s
SUCCESS: Run Program Complete
```

O tempo acima inclui compilação e execução da primeira sessão. A repetição na IDE abriu o menu e criou uma partida de economia Clássica e ilha Equilibrada no slot livre 4. O teste observou coleta, venda, pagamento de dois impostos e escolha de melhorias. A partida chegou ao dia 3 com 54 segundos restantes no relógio, cerca de 5 min 06 s de simulação. Ao pausar, a interface informou que o mundo estava salvo. A execução terminou pelo menu com o seguinte Output:

```text
Runner.exe DONE (0)
Igor complete.
elapsed time 00:05:51.1935098s
SUCCESS: Run Program Complete
```

### Verificação estática de P2

- As remoções de colhedora e pedreira e a correção de `owns_position(_x,_y)` vieram de P0. P2 preserva a migração v1 → v2, usa o resultado validado ao salvar e copia o snapshot antes de migrar ou aplicar o mundo. A captura também devolve uma cópia profunda.
- **Jogar** abre o seletor de mundos diretamente. A loja de ilhas anula a entrada local sem sair do Step do avatar. A URL de produção já estava removida na árvore reconciliada. O probe e a arena locais continuam disponíveis para preparação de P4.
- `spr_arvore.yy` coincide com `origin/main` em `d2daf31`. O validador aceita a caixa manual histórica (11, 38, 53, 67) somente para esse recurso, e o guard confere o hash do metadado restaurado e dos PNGs preservados.
- A gravação usa temporário verificado, instalação por renomeação e recuperação de `.bak`. A API GML documenta renomeação, sem estabelecer uma garantia de substituição atômica do arquivo principal no Windows. Os testes simulam falhas de escrita e recuperação, e a durabilidade em queda de energia segue sem prova. [Manual do GameMaker sobre arquivos](https://manual.gamemaker.io/beta/en/Additional_Information/The_File_System.htm)

Para o teste de gameplay pelo dono, abra **Jogar**, confira os slots e use um mundo de teste para abrir e fechar a loja de ilhas enquanto tenta se mover. Depois pause, volte ao menu e reabra o mundo para conferir posição, estoque e dia. Em um slot separado, uma cópia de save v1 com máquinas aposentadas permite conferir reembolso, itens excedentes, atalhos e ausência de crédito duplicado ao recarregar.

### Verificação de P3

- Foram mantidas 50 salas simultâneas com 200 jogadores via HTTP em loopback e relógio simulado. Os testes conferiram isolamento por sala, papéis, entrega, ACK e rejeição de tickets inválidos, reutilizados e de outra conta. O fuzz passou 256 cargas inválidas e verificou a sequência e as filas após as rejeições.
- A API validou JWTs sintéticos no modo sem autenticação dev. O processo abortou ao tentar iniciar com dev em modo produção ou ambiente Railway. As rotas de arena e registro sintético ficaram indisponíveis no modo JWT.
- PostgreSQL em memória executou a migração duas vezes na mesma transação, conferiu o checksum do histórico, testou RLS e os papéis `anon`, `authenticated` e `service_role`, conferiu nomes Unicode, execução de `delete_account` pelo papel de serviço, cascatas, fila de exclusão e expiração. O teste não representa Data API, Auth e Storage gerenciados nem concorrência entre processos de banco.
- `python tools/run_checks.py`: 64 testes Node com zero falhas, varredura sem ocorrências e `npm audit` com zero vulnerabilidades reportadas. O vetor de protocolo v1 já é exercitado no Node. A reprodução no GML pertence à integração do transporte.

## Base e escopo

Base do trabalho: ZIP `automation0-revisao-profunda.zip`, comentário Git `9d45cfae0b9e0f9a10531360e0a625ffa3d4c861`, exportado sobre `multiplayer-port` remoto `a8e662c9440ac5c51613a42e011bcdadb721f5bd`. Histórico local reconstruído; não fazer merge de históricos independentes. O branch remoto foi conferido nesta execução e não mudou. O terminal não resolve `github.com`; não houve push. Patch cumulativo destinado à base remota original, sem force push. Nenhum sprite alterado no lote, inclusive metadados de árvore: a divergência histórica de bbox indicada no diagnóstico não foi revertida porque a proveniência já protege o arquivo atual e o proprietário proibiu alterações de sprites protegidos.

Brevo: o proprietário informa que o SMTP já está configurado e solucionou o limite anterior de dois e-mails/hora. Não reconfigurar SMTP, não enviar OTP real nem inferir nova cota ou comprovação de entrega. O laboratório não depende de e-mail. A autenticação real deverá receber tokens obtidos pelo GML diretamente do Supabase Auth, validar no backend e confirmar titularidade/revogação. Não usar a identidade sintética como autenticação real.

## O que foi efetivamente implementado

- `online/lab_server.cjs`: HTTP JSON loopback, sem dependências externas, sessão opaca sintética em memória, amizade, convites, bloqueio/denúncia, sala privada, tickets vinculados à conta/room/relay/geração/papel, revogação, retransmissão idempotente na mesma conexão, polling com confirmação, limites de mensagem/conexão/filas, perda do host com tolerância de 30 s. Node **não simula gameplay**. Apenas `INPUT` (direção -1/0/1) e `STATE` (posições de até quatro membros) são mensagens aceitas. A identidade do remetente é atribuída pelo relay. Não existe chat.
- Um token de sessão sintético só é aceito no laboratório. O processo de linha de comando exige `AUTOMATION0_ENV=local`, bind fixo `127.0.0.1`, rejeita `NODE_ENV=production` e variáveis `RAILWAY_*`; valida `Host`, rejeita `Origin` e cabeçalhos de proxy. Nunca usar em VPN, internet ou produção.
- `obj_menu`: diagnóstico HTTP explícito com `--a0-net-probe`; eco de 1.024 e 16.000 caracteres, timeout de 10 s por etapa, saída de texto sem dados sensíveis. Não altera o fluxo normal e não habilita entrada multiplayer.
- `tools/static_check.py`: adaptação do apêndice do diagnóstico, análise estática complementar (não é parser/compilador GML).
- `online/package.json`, lockfile sem dependências externas, `npm test` executa os testes online.

## Gates

| Gate | Situação | Evidência/limite |
|---|---|---|
| Limpeza anterior | Parcial aprovado | Validador, migração e recuperação simuladas; falta GameMaker |
| M0 HTTP | Validado para o caminho HTTP local | Servidor testado com Node e probe aprovado no GameMaker pelo proprietário |
| M1 movimento | Integração local experimental | Dois runners Windows trocaram INPUT/STATE e detectaram perda do host. Um teste adicional enviou entrada direcional ao host GML e confirmou movimento e parada nas posições publicadas. |
| M2 inventário por jogador | Aprovado no laboratório | O dono aprovou fabricação, cancelamento e excedente na arena e na Room1. O host aplica a mesma lógica de crafting aos estoques por conta. A mochila de dois slots foi usada para reproduzir o excedente. |
| M3 construção/coleta/crafting | Parcial | O dono aprovou coleta, fabricação, colocação e demolição do depósito na Room1. A interface nativa com 80 slots, mão, barra rápida, fila e depósito compartilhado passou no teste técnico. A serraria usa a produção nativa no host, com entrada, combustível, progresso e saída replicados. O teste Windows VM confirmou que a receita aguarda combustível, produz duas tábuas e permite retirar a saída. O playtest do inventário, depósito compartilhado e serraria está pendente. |
| M4 replicação | Pendente | Sem snapshot de mundo, deltas, IDs estáveis ou tombstones |
| M5 voto, pausa, loja | Pendente | Exclusividade e fluxo GML não integrados |
| M6 saves e escala | Pendente | Sem persistência online ou paridade comprovada |
| SQL | Bloqueado | Executor local retorna 77; nenhum banco alterado |
| Supabase Auth real | Pendente | Brevo já configurado segundo proprietário; JWT, revogação e entrega real não testados |
| Segurança de produção | Bloqueado | Redis, persistência, TLS, validação de gameplay e testes reais faltam |
| Build e clientes GameMaker | Parcial | Compilação Windows VM e teste automatizado com dois runners aprovados para a arena. Teste manual dos controles nas duas janelas e gameplay em mundo compartilhado pendentes. |
| Push | Bloqueado | DNS do terminal indisponível; não publicar parcialmente o pacote cumulativo |

## Protocolo experimental v1

POST JSON autenticado por `Authorization: Bearer <token sintético>`. `GET /health` informa `gameplay:false`. `POST /lab/register` recebe `name` e retorna conta, código de amizade de dez dígitos e token aleatório (não registrar token em logs). `POST /friends/request {code}`, `/friends/inbox {}`, `/friends/accept {account}`. `POST /room/create {max}`, `/room/invite {room,account}`, `/room/join {room}`. `POST /relay/ticket {room}`, `/relay/connect {room,ticket}` devolve canal vinculado à sessão. `POST /relay/send {channel,seq,type,payload}` aceita somente INPUT `{x,y}` de cliente e STATE `{players:[{id,x,y}]}` de host. Sequência começa em 1; repetição idêntica do último envio é reconhecida sem duplicar; lacunas rejeitadas. `POST /relay/poll {channel,ack}` retorna até 16 eventos, repetidos até confirmar o campo `delivery`; ACK começa em zero e não pode ultrapassar último evento entregue. Heartbeat por polling/envio em menos de 10 s. `/relay/disconnect` encerra canal; `/room/leave` sai da sala. Host perdido invalida todos os canais e tickets da sala, sem transferência de autoridade; reconectar exige tickets novos. `epoch:1` é a época única do laboratório por UUID de sala, não um mecanismo de deduplicação de gameplay persistente. Cada novo canal começa com sequência zero. Não usar esta versão para comandos mutáveis de mundo: deduplicação entre reconexões e saves ainda não existem.

Limites locais: 256 contas sintéticas por processo, máximo 4 por sala, 64 eventos pendentes por canal, 64 KiB por corpo, até 16 eventos por poll, 10 s sem atividade, sessão de 1 h. Sem senha opcional de sala, sem autenticação real, sem capacidade de 50 salas demonstrada. Polling imediato, não WebSocket nem long polling. Filas são descartadas ao desconectar; nenhuma promessa de recuperar gameplay. Não há dados persistidos no relay. Uso apenas em loopback. Reiniciar zera identidades e estado do laboratório.

## Execução

### Arena de movimento no Windows

Inicie o relay com `$env:AUTOMATION0_ENV = 'local'; node online/lab_server.cjs` na raiz do projeto, na porta padrão 8788. Execute duas cópias do mesmo build Windows na mesma máquina:

1. Abra o anfitrião em Jogar → Criar jogo online e copie o código exibido. No runner com console, ele também aparece após `A0 MOVEMENT JOIN`.
2. Abra o convidado em Jogar → Entrar em jogo online com o código. Cada código admite um convidado. Para repetir o teste, abra um novo anfitrião.
3. Use as teclas de movimento já configuradas nos dois processos. Confira movimento diagonal, desaceleração, limite da arena e atualização dos dois personagens quando cada janela recebe foco.
4. Saia do convidado com Esc e confirme que o personagem some do anfitrião. Em outra sessão, feche o anfitrião e confirme que o convidado recebe o aviso de encerramento.

A arena usa o menu inicial como sala de teste, com limites próprios e sem mundo, inventário ou saves de partida. O relay é local, e a posição vem exclusivamente da simulação do anfitrião. A etapa ainda não inclui predição no convidado ou replicação de terreno e colisões do mundo.

### Cooperativo com até 4 jogadores

O anfitrião mantém uma lista de convidados (conta, avatar, HELLO pendente, último INPUT, voto). Cada convidado recebe o seu HELLO e a sua mochila em `world.bags[conta]`; `taken` lista as construções abertas pelos outros jogadores. Votos do dia somam anfitrião e todos os convidados (empate: voto do anfitrião, depois sorteio). Itens sem dono vão ao jogador mais próximo; os com dono voltam só a quem quebrou. O relay aceita `/lab/movement/create {max: 2..4}` e mantém o código válido até a sala encher; o teste `mundo cooperativo para 4` cobre vagas, HELLO por conta e mochilas. Ainda sem verificação em GameMaker: testar 3 e 4 janelas (Jogadores e Posição da janela nas telas online).

### Extrator mineral no cooperativo

A receita do extrator entra no lab (obj_draw_GUI) e ele só encaixa na grade de 64 sobre uma jazida com reserva (`scr_world_build_valid`). A lógica de extração foi movida sem mudança de comportamento para `scr_world_step_extraction` (usada pelo Step normal e, no lab, só pelo anfitrião). O estado leva o extrator como construção com `type`, 5 saídas, combustível, `timer` e `duration`; o convidado abre a interface, coloca combustível e retira blocos pelos slots 2000 a 2004. Limites: o contador "Extraídos" aparece zerado para convidados; prospecção (tecla P) fica desligada no lab; extrator ainda não entrega para esteiras ou máquinas vizinhas. Teste no GameMaker: craftar o extrator, posicioná-lo sobre uma jazida, abastecer com madeira ou carvão e retirar os blocos pelo convidado.

### Esteiras no cooperativo

As construções do anfitrião (marcadas com `lab_machine_host`) agora seguem o Step normal de `obj_parent_construcao` no lab: portas, esteiras, saída direta das máquinas e depósito; as réplicas do convidado continuam paradas e só mostram o estado. Receitas liberadas: esteira, esteira à direita e à esquerda (R gira a direção; o comando de posicionar leva `angle`). O estado leva a lista `belts` (até 128: posição, vida, chave, tipo, direção, item e progresso) e o convidado cria, atualiza e remove as réplicas. Esteiras não abrem interface. Não incluídos: esteira rápida e expressa, divisor, unificador, ponte e montadora logística. Teste no GameMaker: extrator sobre jazida, esteira ligando ao depósito e conferir que os blocos andam e chegam nas duas janelas. Atenção: o Step normal passa a rodar também no depósito e na serraria do anfitrião, então vale conferir que ambos seguem iguais.

### Macaco recrutável e cabana de extração

O macaco selvagem entra na lista de recursos do lab (aparece para todos) e o clique do jogador com uma banana no inventário o recruta: gasta a banana e o item macaco vai só para o recrutador. A cabana de extração é posicionável e roda no anfitrião pelo Step normal (macacos coletam, comem e entregam); o convidado abre a interface, coloca macaco e comida e retira a coleta. Recursos derrubados pelos macacos agora também avisam os convidados (`global.lab_broken_extra`). Não incluídos: ferramenta de coleta, papéis de transporte e reparo e o aviso de "falta banana" para o convidado. Teste no GameMaker: recrutar com banana, posicionar a cabana perto de plantas, colocar o macaco e comida e conferir que a coleta aparece e que os recursos somem nas duas janelas.

### Gerador e energia no cooperativo

Gerador, poste, painel solar e acumulador podem ser posicionados e entram no estado do mundo como construções com `type`; a rede de energia roda só no anfitrião (obj_game) e as réplicas do convidado apenas aparecem. O gerador abre a interface normal para combustível. As receitas desses itens dependem das cadeias de fabricação, agora liberadas (ver o catálogo completo abaixo). Máquinas elétricas (forno elétrico e prensa industrial) também seguem fora do lab.

### Catálogo completo no cooperativo

O filtro que limitava o lab a tábua, depósito e serraria foi removido: todas as receitas aparecem (sujeitas às tecnologias do grupo) e toda construção do catálogo pode ser posicionada, com direção (R), exceto ponte, caixa de venda e replantadora (a ponte é piso e a replantadora cria árvores fora do mundo sincronizado). Qualquer máquina vai no estado com tipo, direção, modo, entradas, saídas (até 5), combustível, receita ativa e andamento; esteiras de qualquer nível, divisor e unificador usam a lista `belts`. O relay não conhece mais um catálogo fixo: confere só formato e limites (32 construções fora esteiras, 128 esteiras, 64 KiB por resposta). Antes havia quatro limites; agora: (1) o convidado também pede ao anfitrião modo de receita, giro (R), reparo (H), colar configuração (V), papéis dos macacos, prioridade e filtro do divisor e instalação de módulos (ops `mode`, `rotate`, `repair`, `paste`, `role`, `demand`, `dfilter`, `module` do canal de mochila; o anfitrião confere alcance, tecnologia e inventário do convidado); (2) o estado leva 16 construções por vez em rodízio (mais as que alguém está usando) e 96 esteiras por vez, junto de `depot_keys` e `belt_keys` com todas as chaves existentes, então não há mais teto prático de 32 construções, só o de 1024 construções e 2048 esteiras; máquinas mudam na tela do convidado com atraso de até cerca de meio segundo; (3) depósito mantém a direção, e produção total, módulos, papéis dos macacos e filtro do divisor aparecem na réplica; (4) plantação, curral e laboratórios não têm código especial além dos caminhos genéricos (receitas, entradas, saídas e combustível), então seguem o mesmo fluxo; continuam sem teste no GameMaker. Teste sugerido: uma cadeia completa (extrator, esteira, fundição, prensa, montadora) e abrir cada máquina pelo convidado.

### Salvar e continuar o mundo cooperativo

O anfitrião salva ao fim de cada dia (o mesmo autosave do solo) e ao fechar a janela, em arquivos próprios no perfil do jogo: `coop_save_N.json` (o mundo, no mesmo formato do save solo) e `coop_players_N.json` (inventários dos convidados). Os saves do jogo solo não são tocados. Espaço N de 1 a 4 em Criar jogo online ("Espaço do mundo"). Para continuar, escolha "Mundo: continuar salvo"; os convidados entram normalmente com o código. Atenção: criar um mundo novo no mesmo espaço sobrescreve o save no fim do primeiro dia. Como ainda não há login real, os inventários dos convidados voltam pela ordem de chegada (o primeiro a entrar recebe o primeiro inventário guardado). Para o convidado enxergar o mundo restaurado, o estado agora leva todos os recursos em rodízio (48 por vez) e, a cada segundo, a lista de posições existentes; o convidado cria o que falta e apaga o que sobrou. Limitação conhecida: ilhas vizinhas compradas e pontes (terreno) ainda não são enviadas ao convidado (pendência 8). Teste: jogar até o fim de um dia, fechar tudo, continuar com 2 jogadores e conferir máquinas, recursos, dinheiro, dia e inventários.

### Pausa local, reconexão e escala por jogadores

**Pausa local:** Esc (sem inventário ou construção em uso) abre um menu só para aquele jogador, com "Voltar ao jogo" e "Sair da sala"; o mundo continua para os demais e o jogador pausado fica parado. O anfitrião salva o mundo ao sair da sala. **Reconexão:** se o convidado perder o canal (sem resposta em 3 s, socket fechado, falha de envio ou HTTP), ele tenta reabrir 5 vezes com o mesmo login e retoma a troca de estados sem recarregar o mundo; o inventário fica guardado enquanto ele estiver na sala. A queda do anfitrião continua encerrando a sala. **Escala:** com N jogadores (opção Jogadores ao criar a sala), o imposto cresce 60% por jogador extra (`scr_lab_tax_factor`) e a capacidade de recursos por ilha multiplica por N (`scr_lab_capacity_factor`); os valores são iniciais e ficam num só lugar para balancear. Tamanho da ilha e preço dos lotes não mudam por jogador. Teste: derrubar a rede do convidado por alguns segundos (desconectar o Wi-Fi) e conferir se volta; conferir o imposto do dia 1 com 2, 3 e 4 jogadores.

### Suíte local

```powershell
cd C:\Jogos\automation0
python tools/run_checks.py
$env:AUTOMATION0_ENV="local"
node online/lab_server.cjs
```

Porta 8788 por padrão. Em outro PowerShell, `Invoke-RestMethod http://127.0.0.1:8788/health` confirma que o laboratório está disponível. A suíte usa portas efêmeras próprias e não depende desse processo. Para o GameMaker, ver `ROTEIRO_TESTE_REAL.md`.

Referências oficiais consultadas: Node HTTP v22 (https://nodejs.org/download/release/latest-jod/docs/api/http.html), GameMaker HTTP (https://manual.gamemaker.io/beta/en/GameMaker_Language/GML_Reference/Asynchronous_Functions/HTTP/http_request.htm), parâmetros (https://manual.gamemaker.io/lts/en/GameMaker_Language/GML_Reference/OS_And_Compiler/parameter_string.htm), Supabase OTP (https://supabase.com/docs/guides/auth/auth-email-passwordless), limites (https://supabase.com/docs/guides/auth/rate-limits). Investigação de 50 fontes por tema não concluída.

## Revisão dos menus (visual, teclado e pausa online)

Sem mudança de regras, economia ou controles da partida. Só os menus mudaram, e ainda **sem verificação no GameMaker**:

- **Visual:** todos os botões usam o mesmo estilo dos cartões do seletor de mundos (fundo azul-escuro, borda fina, faixa dourada no botão sob o mouse, com o foco do teclado ou escolhido). Menu principal e pausa têm painel translúcido atrás dos botões. Novo mundo ganhou o cabeçalho com divisor em losango; ilha e economia escolhidas aparecem com a faixa dourada, sem o "> " do texto.
- **Teclado:** setas movem o foco para o botão mais próximo naquela direção (em todas as telas); Enter ou Espaço confirmam; o mouse retoma o controle ao se mover sobre um botão; Esc continua voltando. Em Novo mundo e Entrar em jogo online, o Enter antigo (começar / entrar) vale enquanto nenhum botão tem foco.
- **Pausa online igual à do solo:** Esc abre o mesmo menu "Pausado" (Voltar ao jogo, Configurações, Sair), sem congelar o mundo; o anfitrião ganha "Copiar convite" e a saída se chama "Sair da sala" (a confirmação avisa que, para o anfitrião, a sala encerra). O jogador pausado fica parado e o jogo por trás não recebe cliques. A faixa de status do topo só aparece quando há algo a avisar (aguardando jogadores, conectando, erro, interface em uso).
- **Textos:** "Começar mundo", "Tipo de ilha (conquistas: N)", seed "deixe vazio para sortear".

Teste: percorrer todos os menus só com o teclado; pausar no mundo online (host e convidado) e conferir que o mundo segue para o outro jogador; sair da sala pelo menu; clicar em "Voltar ao jogo" sem que o clique atinja o mundo.

## Online: ilhas, pontes e caixas de venda (a testar no GameMaker)

- **Compra de ilhas (tecla M):** o convidado abre o mapa, clica na ilha e o pedido (`kind:"land"`, coluna/linha em x/y) vai ao anfitrião, que valida bioma, vizinhança e moedas pelo mesmo `buy_land` do solo. As ilhas compradas voltam no estado (`lands`) e o convidado cria o chão localmente. Teste: comprar com o convidado, conferir o saldo nos dois, o aviso "Ilha adquirida" e os recursos nascendo só pelo anfitrião.
- **Ponte:** encaixe em grade de 64, sem identificador de máquina; o estado leva a lista (`bridges`, só cresce).
- **Caixa de venda:** identificador derivado da posição (igual nas duas pontas); o estado leva `sell_places`.
- **Replantadora:** liberada; só o anfitrião planta e a árvore chega ao convidado pelo estado dos recursos.
- **Preço de ilha:** no online cresce como o imposto (+60% por jogador extra). Também: estatísticas multiplayer na tela própria, fim de jogo do convidado com "Sair da sala" e fundos escuros em configurações, conquistas e estatísticas.

## Balanceamento e feedback (revisão de design)

- Recursos naturais somem no mesmo quadro em que a vida zera (sem animação de morte).
- Imposto clássico: crescimento diário 1,42 → 1,33 (dia 10: 540 → 240; dia 20: 5400 → 2700; dia 30: 13400 → 10200). `node tools/audit_economy.cjs` volta a funcionar.
- Upgrades: cada nível já escolhido reduz o peso de sorteio (÷(1+0,35·nível)); a cada 5 dias uma carta Rara/Épica é garantida; cartas sem limite mostram "Nível N → N+1".
- HUD: "+N" ao ganhar moedas, barra fina do dia e tom quente nos últimos 20 s (some com efeitos desligados).
- A validar jogando: se o dia 10–20 ficou fácil/difícil demais, ajustar `growth` em `scr_economy_rules`.

## Evoluções, conquistas de estilo e feedback (segunda revisão)

- **Evoluções (sinergias):** 5 cartas douradas (Linha de montagem, Rede logística total, Mão de obra veterana, Manejo sustentável, Reforma tributária) aparecem quando duas melhorias atingem os níveis pedidos; cada uma soma níveis às duas de origem e sempre entra na oferta quando disponível. Entram no fim de `upgrade_pool` (saves antigos continuam válidos).
- **Conquistas de estilo (categoria "Estilo", primeira página):** Na corda bamba, Banco central, Queima de estoque, Idade da pedra, Todos os ovos na mesma cesta, Macarrão logístico, Mais que a soma das partes, Sinergia total, Biblioteca da ilha, Veterano da ilha. As marcadas como secretas mostram só uma pista até desbloquear.
- **Esteiras:** já não consumiam combustível nem energia (`use_fuel` devolvia verdadeiro); agora o Step fixa isso explicitamente.
- **Preço das esteiras rápida/expressa:** mantido. O preço de venda é metade do valor dos materiais de propósito (evita ganhar dinheiro revendendo construção).
- **Feedback:** números flutuantes "+N" no mundo nas vendas manuais; ciclo do dia com amanhecer frio e entardecer quente (some com efeitos desligados).

## Online: paridade com o solo (terceira revisão)

- **HUD completo** na partida online (dia, tempo, moedas, imposto, avisos, conquistas). O relógio do convidado segue contando entre um estado e outro; o anfitrião decide o fim do dia. Ao virar o dia o convidado vê "Imposto pago: N moedas".
- **Prospecção (P)** no extrator: pedido `kind:"prospect"`; o anfitrião cobra engrenagens/cerâmicas da bolsa de quem pediu e as moedas do grupo; a jazida renovada aparece para o convidado pela lista `deposits`.
- **Conquistas compartilhadas:** o que o anfitrião desbloqueia na sessão (`achievements` no relógio, até 12) é desbloqueado também no perfil dos convidados, com o cartão de conquista.
- **Macaco selvagem:** o convidado sem banana recebe o mesmo aviso do solo.
- **Dicas de meta** ficam neutras para o convidado (os contadores de produção são do anfitrião).
- Continuam diferentes de propósito: reroll (votação do grupo) e pausa que não congela o mundo.

## Sala de espera online (lobby)

- Criar sala ou entrar leva à **sala de espera** (menu), não direto ao mundo. Ninguém aparece no mundo até o anfitrião clicar em **Começar partida**.
- Telas de criar e entrar têm o campo **Seu nome** (até 16 caracteres, salvo nas configurações; Tab troca de campo ao entrar).
- Lista de jogadores (até 4) com nome, avatar, conexão e "pronto"; nomes repetidos ganham número. O convidado marca **Estou pronto**.
- Regras (só o anfitrião, só em mundo novo): ilha inicial, economia, semente (Sortear) e modificadores (lista ainda vazia). Convidados veem os valores atualizados ao vivo. Mundo salvo mostra espaço e dia, sem edição.
- O anfitrião pode começar sozinho; quem chegar depois entra com a partida em andamento (recebe as regras no HELLO).
- Esc ou **Sair da sala**: o anfitrião com convidados confirma antes (sair encerra a sala).
- Relay: nova mensagem `LOBBY` (anfitrião: `phase/seed/scenario/economy/mods/ready`; convidado: `ready`) e `rules` opcional no HELLO.
- Testar: criar sala, entrar com 2º cliente, alternar pronto, mudar ilha/economia, começar; ambos devem abrir o mesmo mundo (mesma seed/ilha/economia). Fechar o convidado na espera deve liberar o lugar.

## Spawn independente, caminhos de build e modificadores de mundo
- Cada ilha tem três canais de geração natural (recursos, comida, animais), cada um com capacidade, temporizador e cursor próprios. Teste: encher só os animais e confirmar que recursos e comida continuam surgindo.
- Novas cartas (`lumberjack`, `rich_vein`, `orchard`, `ranch`, `spec_fertility`, `spec_husbandry`, `greenhouse`, `pen_care`, `kitchen_pro`, `chef`, `tailor`, `overclock`, `contracts`, `cartographer`) e seis evoluções cruzadas entram no fim de `upgrade_pool`; cada carta mostra seu caminho ao lado da raridade. Saves antigos continuam válidos (índices preservados).
- Modificadores de mundo (`world_mod_catalog`): rush, lean, wild, deep, frontier, agrarian. Escolhidos no novo mundo solo ou na sala de espera; gravados em `game.world_mods` no save e enviados aos convidados em `rules.mods`. Teste: ligar "Corrida do ouro" e conferir imposto +25% e vendas +25%.
- Conquistas novas: categorias "Caminhos" e "Mundo".
