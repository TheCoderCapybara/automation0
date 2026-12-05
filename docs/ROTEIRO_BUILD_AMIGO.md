# P7 — Build para o amigo

## O que já é possível e o que ainda não é

| Cenário | Situação |
| --- | --- |
| Amigo joga o modo solo com a build **Default** | ✅ Possível. Não usa rede nem servidor. |
| Dois jogadores no **mesmo computador** (duas janelas) | ✅ Possível, com o servidor local e a build **MovementLab**. |
| Amigo em **outro computador**, pela internet, sem VPN | ⛔ Implementado, aguardando teste real. Usa um túnel gratuito do Cloudflare. Ver a seção abaixo. |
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

## Jogar com o amigo pela internet (grátis, sem VPN) — ⛔ aguardando teste real

O servidor continua preso a `127.0.0.1`. O amigo chega por um túnel gratuito do Cloudflare (`trycloudflare.com`, sem conta), que roda no computador do anfitrião. O túnel só é aceito com uma chave aleatória de 128 bits, gerada a cada início do servidor.

**Só o anfitrião, uma vez:** instale o `cloudflared` com `winget install Cloudflare.cloudflared`.

**Anfitrião, cada partida:**

1. Servidor em modo túnel, em uma janela que fica aberta: `$env:AUTOMATION0_ENV = 'local'; $env:AUTOMATION0_LAB_TUNNEL = '1'; node online/lab_server.cjs`. Ele imprime a **Chave dos amigos**.
2. Túnel, em outra janela que fica aberta: `cloudflared tunnel --url http://127.0.0.1:8788`. Ele imprime um endereço como `https://nome-aleatorio.trycloudflare.com`. Use só a parte `nome-aleatorio.trycloudflare.com`.
3. Abra o anfitrião normalmente: `& 'C:\Jogos\saida\Automation0.exe' --a0-world-host`. Ele usa o servidor local direto, sem chave.
4. Envie ao amigo o código da sala, o endereço do túnel e a chave.

**Amigo** (precisa do `.exe` da configuração MovementLab, gerado como no início deste roteiro):

```powershell
& 'C:\caminho\Automation0.exe' '--a0-world-join=CÓDIGO' '--a0-server=nome-aleatorio.trycloudflare.com' '--a0-key=CHAVE'
```

**Custo:** R$0. O tráfego passa pela internet do anfitrião. O endereço do túnel muda a cada vez, e a chave também. Feche o `cloudflared` e o servidor ao terminar.

**Segurança:** pedidos vindos do túnel sem a chave certa recebem 403. A conta de desenvolvimento só existe com `AUTOMATION0_ENV=local`. Não compartilhe a chave publicamente.

**Limites atuais:** o laboratório tem só anfitrião e um convidado. Quatro jogadores ficam para a etapa seguinte.

## Sala de 3 ou 4 jogadores (no mesmo computador)

1. Anfitrião com a quantidade de jogadores: `& 'C:\Jogos\saida\Automation0.exe' --a0-world-host --a0-players=4`.
2. Cada convidado em outro PowerShell, com o código exibido e a posição da janela (1, 2 ou 3):
   `& 'C:\Jogos\saida\Automation0.exe' '--a0-world-join=CÓDIGO' '--a0-players=4' '--a0-slot=1'` (depois `--a0-slot=2` e `--a0-slot=3`).
3. Com 3 ou 4 jogadores as janelas formam uma grade 2x2 (anfitrião no canto superior esquerdo). Para jogar com amigos pelo túnel, cada um usa o próprio `--a0-slot` e os mesmos `--a0-server`/`--a0-key`.
4. A sala fecha para novas entradas quando todas as vagas são ocupadas; o jogo pode começar com menos gente que o total.
