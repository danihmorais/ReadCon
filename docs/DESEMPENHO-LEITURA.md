# Salvamento de anotações e lembretes de revisão na Web

Medição de 27/12/2026 no Chrome do GitHub Actions, em modo de teste Flutter.
A [execução comparativa](https://github.com/danihmorais/ReadCon/actions/runs/52156564234/job/161279491610)
rodou as duas versões na mesma sessão. Os resultados aparecem no log com a marca
`RCBENCH`. O commit `83161c1` contém a implementação anterior usada na comparação.
Os tempos dependem do navegador e da máquina. Não houve medição em dispositivo móvel.

## D2 — Adição de um traço

Cada rodada adicionou 26 traços, um por gravação. A tabela mostra a mediana das
últimas 21 gravações de cada rodada, na ordem de execução. O tempo inclui
preparação, gravação no IndexedDB e atualização do contador de anotações.
O teste usa 50 traços sintéticos por página, com listas de pontos vazias,
para isolar o custo do índice. Também verifica a reabertura do livro.

| Traços iniciais | Anterior | Otimizada | Otimizada | Anterior |
|---|---:|---:|---:|---:|
| 500 | 8,1 ms | 7,6 ms | 7,3 ms | 7,5 ms |
| 10.000 | 29,3 ms | 13,5 ms | 12,7 ms | 29,2 ms |

No livro maior, a linha principal passou de 741.291 para 69.566 bytes.
Essa medida exclui os registros separados de conteúdo e hashes da página.
A ordem global continua na linha principal. O agrupamento ainda percorre as
anotações. O ganho depende de quantas páginas mudam por gravação.

O limite de 1.024 anotações é uma escolha de implementação para evitar registros
extras em livros pequenos. A separação ocorre na primeira gravação elegível
com as anotações carregadas e permanece até o índice ficar vazio. Os hashes e
o conteúdo da página são gravados na mesma transação. O backup mantém seu formato.

## D4 — Próxima revisão

Foram usados 50 baralhos carregados, com todos os cartões agendados para o dia
seguinte. Cada lote contém 50 consultas e invalida um baralho por consulta.
A tabela mostra a mediana do tempo médio por consulta nos últimos 11 de 14 lotes.
A medição cobre o cálculo do próximo vencimento, sem gravar o baralho ou enviar
uma notificação.

| Cartões | Anterior | Otimizada |
|---|---:|---:|
| 1.000 | 0,022 ms | 0,006 ms |
| 50.000 | 1,134 ms | 0,028 ms |

Baralhos sem alterações reutilizam o vencimento calculado. A primeira consulta,
a invalidação de todos os baralhos e a detecção imediata de um cartão vencido
têm custos diferentes deste cenário.

## Repetir a medição da versão atual

Com Flutter, Chrome e dependências do projeto preparados, execute
`flutter test --no-pub --platform chrome --reporter expanded test/performance_storage_browser.dart`.
O CI executa o mesmo arquivo por meio de `tool/test_cards_web.sh`.
Os testes verificam persistência, contagem e vencimentos sem exigir tempos fixos.

## Biblioteca, sincronização e busca por pasta

A [segunda medição no Chrome](https://github.com/danihmorais/ReadCon/actions/runs/52158753094/job/161286467017)
comparou a criação de todos os cartões da biblioteca com a criação sob demanda.
O teste usa os mesmos cartões de livros TXT, alterna a ordem das duas variantes
e mede o tempo até o retorno de `tester.pump()`. A tabela mostra a mediana de
nove amostras após uma de aquecimento por variante.

| Livros | Todos os cartões | Sob demanda |
|---|---:|---:|
| 200 | 61,0 ms | 55,8 ms |
| 2.000 | 78,8 ms | 46,3 ms |

Os tempos incluem o trabalho do ambiente de teste Flutter. O ensaio isola
a lista e exclui a leitura inicial do banco, a busca, a classificação e a
renderização de capas PDF. O teste também verifica a abertura do livro certo
após reordenar os itens e a remoção de cartões distantes durante a rolagem.

Na mesma execução, montar a referência das posições de leitura consumiu
0,3 ms com 200 livros e 2,9 ms com 2.000. A sincronização sem alterações
dispensa essa etapa nos dois provedores. Os tempos excluem solicitações de rede.

O teste de busca em `test/card_library_test.dart` registra quantos baralhos
foram decodificados para localizar uma palavra em um cartão de uma subpasta.
Ele compara a busca global e a busca restrita a uma pasta entre 50 baralhos
com 100 cartões cada, contando as leituras pelo carregador de cada baralho.
