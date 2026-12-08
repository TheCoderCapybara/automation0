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

## Jogar online (servidor e túnel automáticos)

O jogo abre sozinho o servidor e, se houver, o túnel gratuito. Quem cria a sala precisa só de:

- **Node.js** instalado (nodejs.org, versão 22 ou maior), e a pasta `online` do projeto (com `node_modules`) em um destes lugares: ao lado do `.exe`, na pasta acima dele, ou em `C:\Jogos\automation0\online`.
- **cloudflared**, só para amigos em outras redes: `winget install Cloudflare.cloudflared` (feche e abra o jogo depois). Sem ele, a sala funciona só neste computador.

**Anfitrião:** Jogar → **Criar jogo online** → escolha jogadores, mundo novo ou salvo e o espaço → **Criar sala**. O jogo espera o servidor (e o túnel) abrirem; se o túnel demorar, o botão "Jogar sem túnel" libera a sala só para este computador. Quando a sala abre, o **convite já fica copiado**: cole (Ctrl+V) no WhatsApp ou onde quiser. Esc → **Copiar convite** copia de novo.

**Amigo (qualquer rede):** Jogar → **Entrar em jogo online** → cole o convite → **Entrar**. O convite tem o código, o endereço do túnel e a chave num só texto (`12345@nome.trycloudflare.com@chave`). Na mesma máquina vale só o código de 5 números.

O servidor e o túnel fecham sozinhos cerca de 30 segundos depois que o anfitrião sai da sala ou fecha o jogo. Se já houver um servidor aberto à mão, o jogo usa esse (sem túnel automático).

**Custo:** R$0. O tráfego passa pela internet do anfitrião e o endereço do túnel muda a cada partida.

**Segurança:** pedidos vindos do túnel sem a chave certa recebem 403. A chave é gerada a cada partida. Não compartilhe o convite em público.

**Se falhar:** copie as linhas `A0 NET FALHA` do Output. Elas trazem a rota e o motivo. "O servidor não abriu" quase sempre é Node.js ausente.

**Pacote do amigo anfitrião:** copie para ao lado do `.exe` a pasta `online` com `host_launcher.cjs`, `lab_server.cjs`, `src` e `node_modules\ws`.

A sala fecha para novas entradas quando todas as vagas são ocupadas; o jogo pode começar com menos gente que o total.
