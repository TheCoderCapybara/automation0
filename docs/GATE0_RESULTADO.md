# P4 — Gate 0 de transporte no Windows

**Situação.** Servidor de eco verificado no Node. Projeto GameMaker implementado, não testado em runtime. A escolha de transporte aguarda o Output do teste Windows.

1. Na raiz de Automation0, execute `npm ci --prefix online` se as dependências ainda não estiverem instaladas.
2. No PowerShell, defina `$env:AUTOMATION0_ENV = 'local'` e execute `node online/tools/echo_server.cjs`. O servidor usa `127.0.0.1:8789`.
3. Abra `tools/net_spike/Automation0Gate0.yyp` na IDE GameMaker 2026.1, selecione Windows VM com o runtime LTS 2026.1.x e pressione **F5**. O projeto é separado do jogo e executa o teste automaticamente.
4. Quando aparecer `A0 GATE0 FIM`, envie o runtime e todas as linhas `A0 GATE0` do Output. Se falhar antes disso, envie o primeiro erro da IDE. Feche a janela e encerre o servidor com **Ctrl+C**.

| Transporte | Matriz por rodada | Reconexão | Resultado e latência |
|---|---|---|---|
| T1 WebSocket | Texto UTF-8 e binário de 1 e 100 KiB | Fecha o primeiro socket e abre outro com `network_socket_ws` e `network_connect_raw_async` | Pendente |
| T2 HTTP | Texto JSON e binário de 1 e 100 KiB via `http_request` | O servidor fecha a conexão após cada resposta e o cliente repete a matriz | Pendente |

O tempo exibido é de ida e volta em loopback, com processamento local e entrega no evento assíncrono. O teste HTTP binário mede POST e GET juntos. O servidor guarda os bytes até um único GET ou a expiração de 20 s. Para T1, a duração do estabelecimento de cada conexão aparece separadamente. Este teste usa WS local sem TLS.

Se T1 passar a matriz completa e a reconexão, WebSocket será o transporte escolhido. Se T1 falhar e T2 passar a matriz completa, HTTP será o transporte oficial e a interface Channel abrigará ambos. Se os dois falharem, o gate permanece pendente.

Referências oficiais do GameMaker para as funções exercitadas. [Conexão raw assíncrona](https://manual.gamemaker.io/lts/en/GameMaker_Language/GML_Reference/Networking/network_connect_raw_async.htm) · [Eventos de rede](https://manual.gamemaker.io/lts/en/The_Asset_Editors/Object_Properties/Async_Events/Networking.htm) · [HTTP com buffer](https://manual.gamemaker.io/lts/en/GameMaker_Language/GML_Reference/Asynchronous_Functions/HTTP/http_request.htm)
