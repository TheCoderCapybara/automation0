# P0 — Reconciliação local em 2026-12-03

A branch `cooperativo-integracao` partiu do HEAD local `a8e662c`. Esse commit descende de `origin/main` em `d2daf31`. A branch `main` local apontava para `4f7b38b` e foi preservada. O inventário inicial registrou 13 entradas no stash, que continuam no repositório original.

| Fonte | Decisão |
|---|---|
| Árvore local | Preservados a matriz, crafting com avatar explícito, scripts de construção e ataque, isolamento experimental de perfil, probe HTTP, arena de movimento, relay e testes. As exclusões locais de colhedora e pedreira foram recuperadas após a criação da branch. São 12 PNGs já ausentes no inventário inicial, recuperáveis pelo backup. Os PNGs que permanecem e os recursos do personagem e da caixa de venda mantêm o conteúdo do HEAD de origem. |
| ZIP `automation0-auditoria.zip` | Extraído à parte e comparado com `git diff --no-index`. É anterior ao trabalho local. Os 24 caminhos exclusivos do ZIP correspondem às exclusões originais de recursos aposentados e documentos históricos. Os documentos têm versões arquivadas em `docs/arquivo/`. |
| Patch `automation0-lab-cumulativo.patch` | O check sobre a árvore suja falhou. Em cópia isolada de `a8e662c`, a aplicação por arquivo e a comparação de hashes normalizados mostraram que os trechos cujo check falhou por falta de blob ou contexto já têm o mesmo resultado na árvore local, exceto o validador. O validador local inclui a assinatura parametrizada de `owns_position` e a checagem da ponte no script extraído. |
| Variantes do patch | A árvore local prevaleceu nos 16 caminhos divergentes. Incluem registro dos scripts no YYP, menu e eventos da arena, crafting e construção com ator explícito, destinatário de demolição, proteção da réplica, testes extras do relay, perfil, save e validador. A variante antiga do probe HTTP usa 1.024 e 16.000 caracteres. O laboratório preservado continua com essa cobertura, insuficiente para P4. |

A tag `archive/pre-integracao-20261203` marca o HEAD inicial. O bundle `C:\Jogos\automation0-backup.bundle` passou em `git bundle verify`. A cópia em `C:\Jogos\backup-pre-integracao` guarda 19 arquivos de dados locais, o patch e o executável encontrado em Downloads, a árvore de trabalho e o ZIP. SQLite, dados de usuário e binários de distribuição ficam fora do commit. O checksum da migração exige LF também em checkouts Windows.

## Saída da suíte

`python tools/run_checks.py` saiu com código 0. Trechos da saída:

```text
Checksum SQL íntegro.
285 recursos registrados; 328 frames; 140 tipos de item.
51 receitas de construção; 3 utilitárias; 105 receitas industriais.
163 arquivos GML
OK
0 problemas
164 sprites e 1 diretório(s) órfão(s) verificado(s); 165 protegidos, 0 classificados IA; 841 arquivos íntegros; 33 recursos com múltiplos frames.
ℹ tests 56
ℹ pass 56
ℹ fail 0
375 combinações de receitas; testes de estoque, predecessores, sobras, cancelamento, serialização, ciclos e pesquisa aprovados.
  "seeds": 500,
  "islands": 7500,
Suíte local aprovada. GameMaker e execução PostgreSQL NÃO estão incluídos.
```
