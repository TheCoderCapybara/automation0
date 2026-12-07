# P7 — Build para o amigo

## O que já é possível e o que ainda não é

O modo online faz parte do jogo normal: **Jogar → Entrar em jogo online / Criar jogo online / Mundos**. Não existe mais a configuração MovementLab nem os argumentos de linha de comando.

| Cenário | Situação |
| --- | --- |
| Amigo joga o modo solo (Jogar → Mundos) | ✅ Possível. Não usa rede nem servidor. |
| 2 a 4 jogadores no **mesmo computador** (várias janelas) | ✅ Possível, com o servidor local. |
| Amigo em **outro computador**, pela internet, sem VPN | ⛔ Implementado, aguardando teste real. Usa um túnel gratuito do Cloudflare. Ver a seção abaixo. |

## Gerar o pacote

1. Em `C:\Jogos\automation0`, rode `git pull` na branch `cooperativo-integracao`.
2. Abra `Automation0.yyp` na IDE 2026.1 e escolha **Windows VM** (configuração **Default**).
3. Use **Build → Create Executable**, escolha o alvo **Zip** ou **Installer** e uma pasta de saída conhecida, por exemplo `C:\Jogos\saida`.
4. Confira se o arquivo gerado abre em uma pasta limpa, sem a pasta do projeto presente.

## Teste solo do amigo

Envie o `.zip`, peça para extrair e abrir o `.exe`. Peça para jogar cerca de 10 minutos e anotar travamentos, textos sem acento e itens sem ícone. Isso também vale como teste de regressão do solo.

## Teste online no seu computador

1. Servidor, em uma janela do PowerShell que fica aberta: `$env:AUTOMATION0_ENV = 'local'; node online/lab_server.cjs`.
2. Anfitrião: abra o jogo, **Jogar → Criar jogo online**, escolha jogadores (2 a 4), mundo novo ou salvo e o espaço, e clique em **Criar sala**. O código aparece na tela.
3. Convidado, em outra instância do jogo: **Jogar → Entrar em jogo online**, digite o código, deixe endereço e chave vazios e escolha a posição da janela (1 a 3, uma por convidado). Clique em **Entrar**.
4. Siga o roteiro da fábrica compartilhada em `MATRIZ_ACEITACAO_COOPERATIVA.md`.
5. Se cair, copie as linhas `A0 NET FALHA` do Output. Elas trazem a rota e o motivo.

## Jogar com o amigo pela internet (grátis, sem VPN) — ⛔ aguardando teste real

O servidor continua preso a `127.0.0.1`. O amigo chega por um túnel gratuito do Cloudflare (`trycloudflare.com`, sem conta), que roda no computador do anfitrião. O túnel só é aceito com uma chave aleatória de 128 bits, gerada a cada início do servidor.

**Só o anfitrião, uma vez:** instale o `cloudflared` com `winget install Cloudflare.cloudflared`.

**Anfitrião, cada partida:**

1. Servidor em modo túnel, em uma janela que fica aberta: `$env:AUTOMATION0_ENV = 'local'; $env:AUTOMATION0_LAB_TUNNEL = '1'; node online/lab_server.cjs`. Ele imprime a **Chave dos amigos**.
2. Túnel, em outra janela que fica aberta: `cloudflared tunnel --url http://127.0.0.1:8788`. Ele imprime um endereço como `https://nome-aleatorio.trycloudflare.com`. Use só a parte `nome-aleatorio.trycloudflare.com`.
3. No jogo: **Jogar → Criar jogo online**. O anfitrião usa o servidor local direto, sem chave.
4. Envie ao amigo o código da sala, o endereço do túnel e a chave.

**Amigo:** **Jogar → Entrar em jogo online**, preenchendo código, endereço do túnel e chave (Ctrl+V cola). Cada amigo usa uma posição de janela diferente.

**Custo:** R$0. O tráfego passa pela internet do anfitrião. O endereço do túnel muda a cada vez, e a chave também. Feche o `cloudflared` e o servidor ao terminar.

**Segurança:** pedidos vindos do túnel sem a chave certa recebem 403. A conta de desenvolvimento só existe com `AUTOMATION0_ENV=local`. Não compartilhe a chave publicamente.

A sala fecha para novas entradas quando todas as vagas são ocupadas; o jogo pode começar com menos gente que o total.
