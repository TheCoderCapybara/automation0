# Plano de integração multiplayer e auditoria de isolamento

Base revisada: 4edd901. Este documento descreve requisitos de aceitação, não funcionalidades já concluídas. A infraestrutura em online/ é experimental e não inicia uma partida cooperativa.

## Política da sessão
- 1–4 jogadores, limite escolhido na criação e fixado no save. Desconexão não altera impostos, área, capacidade ou lote. A sessão usa moeda, tecnologias e fábrica compartilhadas; inventário, crafting, mão, hotbar, cooldown, câmera e entrada são individuais.
- Para N vagas: área N× (dimensões aproximadamente sqrt(N)×, respeitando grade de 64), lote de geração N× mantendo intervalo, capacidade natural N×, imposto N× (4× com quatro vagas). Aplicar à inicial e a todas as ilhas adquiridas. Preservar a regra de jazida: ocupa duas e deixa duas vagas. Validar cada tentativa de lote individualmente e nunca ultrapassar capacidade. O singleplayer N=1 mantém seu gerador atual sem modificar seed ou regras.
- Pausa online é menu local, não congela outros jogadores. A escolha diária é global e congela a simulação industrial uma única vez. Anfitrião/servidor escolhe três cartas elegíveis uma vez, envia IDs e prazo monotônico. Primeiro clique destaca, segundo confirma. Contagem sob cada carta, 30 s ou todos os eleitores confirmados. Empates: primeira opção empatada da oferta embaralhada; sem votos, primeira carta. Desconectados não prolongam o prazo; o eleitorado é fixado na abertura. Resultado aplicado uma vez, por dia, no controlador autoritativo.
- Conta por e-mail verificado; e-mail jamais exibido a outros jogadores. Salas privadas por padrão e publicação mediante opção explícita. Senha opcional: hash no servidor, máscara por padrão, revelar localmente somente com ação explícita. Não gravar senha em save ou logs. Pedidos de amizade por código, aceite, remover/bloquear. Sem chat. Não liberar internet pública antes de auditoria de privacidade, abuso, segurança, infraestrutura e autoridade de jogo.

## Auditoria dos acoplamentos existentes e migração necessária
| Sistema | Fonte existente | Migração / invariantes |
|---|---|---|
| Movimento/colisão | obj_player/Step, Create | Um avatar por ID estável; servidor valida direção, velocidade, colisão, alcance; cliente prevê apenas seu movimento e interpola remotos. |
| Câmera | obj_camera | Referência local ao avatar, não ao primeiro obj_player. Cada cliente viewport próprio, zoom e opções locais. |
| Entrada e combate | obj_mouse, obj_player | Comandos sequenciados, servidor valida cooldown, dano, alvo e distância; coleta simultânea resolve uma vez. |
| Inventário | obj_draw_GUI, scr_add_to_inventory | Inventários por jogador fora de UI; alterações transacionais, sem aceitar quantidades/slots finais informados pelo cliente. |
| Crafting | scr_add_to_inventory, obj_draw_GUI | Filas por jogador com reserva e reembolso atômicos; requisitos de tecnologia e perfil validados no servidor. |
| Construção e pontes | obj_draw_GUI, obj_parent_construcao | IDs estáveis; verificar terreno, alcance, posse, ocupação, custo e rotação antes de consumir; conflito de posicionamento não duplica item. |
| Máquinas e combustível | obj_parent_construcao | Um único tick autoritativo; inventários, slots, receitas, módulos, reparos e exportação replicados como deltas. |
| Esteiras/divisores/unificadores | obj_parent_construcao | Resolver transferência determinística em fases; não simular produção no cliente; preservação de quantidade por transação. |
| Energia | obj_game/Step_1, Step_2 | Rede única e caches invalidados por alterações; consumo, bateria e geração no servidor. |
| Fauna | obj_parent_construcao | Domesticação, coleta, manutenção, entrega e alimento verificados uma vez; animação é somente cliente. |
| Terreno e spawners | obj_game, obj_island, obj_spawner | Gerar seed e tamanho uma vez, coordenadas discretas, replicar IDs e biomas; validar propriedade/adjacência. Spawn com lote e cap por ilha. |
| Economia e impostos | obj_game | Uma carteira compartilhada, operações atômicas; imposto aplicado uma vez por dia; mesmo resultado para todos. |
| Conquistas | scr_save, obj_game | Eventos autoritativos e contribuição por participante; separar perfil local editável de conquistas online certificadas. Sem confiar no snapshot do cliente. |
| Save | scr_save | Esquema online separado, jogadores por conta, entidades por ID, fila de votação, RNG, revisão, snapshots atômicos e reconexão. Não usar os quatro arquivos locais como mundo online. |
| Pause, saída e rede | obj_menu | Pausa local, saída individual, host migration ou encerramento seguro, ressincronização completa ao reconectar. |
| Sprites e efeitos | Draw events | Estado visual não muda simulação; cada cliente recorta seu próprio campo de visão e respeita movimento reduzido. |

## Portas de aceite antes de habilitar o botão iniciar online
1. Implementar simulação autoritativa (processo GameMaker dedicado ou port do núcleo GML); mensagens com versão, sequência, tick e IDs estáveis. Não enviar dados de conta dentro do protocolo de mundo.
2. Testar 1/2/3/4 clientes em processos independentes, perda/latência, mensagens duplicadas e desconexão, posições e inventários separados. Tentar duas coletas, dois crafts e duas compras concorrentes com recursos insuficientes.
3. Testar ciclos industriais, módulos, manutenção, filtros, energia e fauna, lote de spawn e áreas para N=1..4. Comparar resultados de snapshots com um único simulador.
4. Testar votação com empate, zero votos, destaque sem confirmação, confirmação repetida, desconexão e reconexão no meio do prazo, relógio divergente e save durante votação.
5. Verificar isolamento: reproduzir todos os testes singleplayer do projeto e comparar geração/tributação/receitas com a base. Compilar GameMaker e medir rede/FPS. Configurar autenticação de e-mail, HTTPS, operações de remoção/exportação de dados, proteção de menores e moderação, backup, observabilidade e testes de autorização do servidor antes de publicar.

## Referências técnicas
- https://manual.gamemaker.io/monthly/en/GameMaker_Language/GML_Reference/Networking/network_connect_raw_async.htm
- https://manual.gamemaker.io/monthly/en/GameMaker_Language/GML_Reference/Networking/network_send_raw.htm
- https://manual.gamemaker.io/beta/en/GameMaker_Language/GML_Reference/Asynchronous_Functions/HTTP/http_request.htm
- https://supabase.com/docs/guides/auth/auth-email-passwordless
- https://nodejs.org/api/crypto.html

## Progresso: laboratório privado
O transporte de revisão/deltas, reconexão e lease de máquina agora existe em `online/sync.cjs` e no menu experimental. A integração dos objetos da fábrica GML permanece uma etapa independente. Não considere os critérios acima aprovados pela execução deste cenário reduzido.

Verificações do laboratório: comandos repetidos, conflito por máquina, transferência de estoque, produção com UI aberta, lease por saída/distância/timeout, retomada com JSON persistido, exclusão de conexão antiga e recuperação por snapshot. Testes de domínio não equivalem a testes HTTP, SQLite real ou quatro executáveis GameMaker.

## Progresso: cooperativo beta
O núcleo separado `online/factory.cjs` adiciona coleta concorrente, materiais, construção em grade, esteiras com direção e buffer, caixa de venda, tributo e votação autoritativa. O servidor continua loopback, sem liberação pública. O mapa reduzido ainda não usa o gerador de ilhas GML, nem a maior parte das receitas e máquinas da fábrica original. Não confundir o beta com a aprovação dos requisitos de aceite.
