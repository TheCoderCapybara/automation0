# P4 — Gate 0 de transporte no Windows

**Resultado.** Aprovado no Windows VM com GameMaker LTS 2026.1.1.30. O dono executou o projeto isolado no commit `1bbf9af` e enviou o Output. WebSocket é o transporte escolhido para o cooperativo.

## Como repetir

1. Na raiz de Automation0, execute `npm ci --prefix online` se as dependências ainda não estiverem instaladas.
2. No PowerShell, defina `$env:AUTOMATION0_ENV = 'local'` e execute `node online/tools/echo_server.cjs`. O servidor usa `127.0.0.1:8789`.
3. Abra `tools/net_spike/Automation0Gate0.yyp` na IDE GameMaker 2026.1, selecione Windows VM com o runtime LTS 2026.1.x e pressione **F5**. O projeto é separado do jogo e executa o teste automaticamente.
4. Quando aparecer `A0 GATE0 FIM`, envie o runtime e todas as linhas `A0 GATE0` do Output. Se falhar antes disso, envie o primeiro erro da IDE. Feche a janela e encerre o servidor com **Ctrl+C**.

| Transporte | Matriz por rodada | Reconexão | Resultado e latência |
|---|---|---|---|
| T1 WebSocket | Texto UTF-8 e binário de 1 e 100 KiB | Duas conexões com `network_socket_ws` e `network_connect_raw_async` | 8 de 8 ecos e 2 de 2 conexões |
| T2 HTTP | Texto JSON e binário de 1 e 100 KiB via `http_request` | O servidor fecha a conexão após cada resposta e o cliente repete a matriz | 8 de 8 ecos |

## Medições do Output

| Transporte | Caso | Rodada 1 | Rodada 2 |
|---|---|---:|---:|
| T1 | Conexão | 26 ms | 7 ms |
| T1 | Texto 1 KiB | 17 ms | 18 ms |
| T1 | Texto 100 KiB | 462 ms | 439 ms |
| T1 | Binário 1 KiB | 2 ms | 11 ms |
| T1 | Binário 100 KiB | 474 ms | 457 ms |
| T2 | Texto 1 KiB | 33 ms | 17 ms |
| T2 | Texto 100 KiB | 17 ms | 17 ms |
| T2 | Binário 1 KiB | 34 ms | 34 ms |
| T2 | Binário 100 KiB | 71 ms | 68 ms |

O tempo exibido é de ida e volta em loopback, com processamento local e entrega no evento assíncrono. O teste HTTP binário mede POST e GET juntos. O servidor guarda os bytes até um único GET ou a expiração de 20 s. Para T1, a duração do estabelecimento de cada conexão aparece separadamente. Este teste usa WS local sem TLS.

T1 passou a matriz e a reconexão, atendendo ao critério de escolha. Os quatro ecos de 100 KiB levaram entre 439 e 474 ms em WebSocket nesta execução. Essa é a referência local para avaliar fragmentação de snapshots em M4. A validação do transporte entre redes e com TLS continua pendente.

Referências oficiais do GameMaker para as funções exercitadas. [Conexão raw assíncrona](https://manual.gamemaker.io/lts/en/GameMaker_Language/GML_Reference/Networking/network_connect_raw_async.htm) · [Eventos de rede](https://manual.gamemaker.io/lts/en/The_Asset_Editors/Object_Properties/Async_Events/Networking.htm) · [HTTP com buffer](https://manual.gamemaker.io/lts/en/GameMaker_Language/GML_Reference/Asynchronous_Functions/HTTP/http_request.htm)
