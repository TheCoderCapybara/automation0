# P7 — Build para o amigo

## O que já é possível e o que ainda não é

| Cenário | Situação |
| --- | --- |
| Amigo joga o modo solo com a build **Default** | ✅ Possível. Não usa rede nem servidor. |
| Dois jogadores no **mesmo computador** (duas janelas) | ✅ Possível, com o servidor local e a build **MovementLab**. |
| Amigo em **outro computador** (LAN, VPN ou internet) | ⛔ Bloqueado. O servidor só aceita `127.0.0.1` (`online/src/config.cjs`) e o GML usa `ws://127.0.0.1:8788/movement` fixo (`scr_net`). Exige uma alteração de código, que só será feita com a sua autorização. |
| Quatro jogadores | ⛔ O laboratório GML tem só `host_actor` e `guest_actor`. O relay aceita mais clientes. |

## Gerar o pacote

1. Em `C:\Jogos\automation0`, rode `git pull` na branch `cooperativo-integracao`.
2. Abra `Automation0.yyp` na IDE 2026.1 e escolha **Windows VM**.
3. Para o solo do amigo, use a configuração **Default**. Para o teste online local, use **MovementLab**.
4. Use **Build → Create Executable**, escolha o alvo **Zip** ou **Installer** e uma pasta de saída conhecida, por exemplo `C:\Jogos\saida`.
5. Confira se o arquivo gerado abre em uma pasta limpa, sem a pasta do projeto presente.

## Teste solo do amigo (Default)

Envie o `.zip`, peça para extrair e abrir o `.exe`. Peça para jogar cerca de 10 minutos e anotar travamentos, textos sem acento e itens sem ícone. Isso também vale como teste de regressão do solo.

## Teste online no seu computador (MovementLab)

1. Servidor, em uma janela do PowerShell que fica aberta: `$env:AUTOMATION0_ENV = 'local'; node online/lab_server.cjs`.
2. Anfitrião: `& 'C:\Jogos\saida\Automation0.exe' --a0-world-host`.
3. Convidado, em outra janela, com o código exibido: `& 'C:\Jogos\saida\Automation0.exe' '--a0-world-join=CÓDIGO'`.
4. Siga o roteiro da fábrica compartilhada em `MATRIZ_ACEITACAO_COOPERATIVA.md`.
5. Se cair, copie as linhas `A0 NET FALHA` do Output. Elas trazem a rota e o motivo.

## Para liberar o amigo em outro computador

Duas decisões do dono, antes de qualquer código:

- Endereço configurável por argumento no GML, no lugar do `127.0.0.1` fixo.
- Servidor aceitar o IP da VPN privada (Tailscale ou ZeroTier, custo R$0). O login dev continuaria bloqueado fora do loopback, então seria preciso uma senha de sala ou o login real.
