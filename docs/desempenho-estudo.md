# Armazenamento de estudo na PWA

## Cartões

O primeiro salvamento completo cria os cabeçalhos dos baralhos no IndexedDB. Coleções antigas mantêm a leitura anterior até esse salvamento. A abertura consulta metadados, contagens e próximo vencimento. A leitura do conteúdo materializa o baralho solicitado. Busca, exportação, vencimento de um resumo e alterações estruturais podem exigir uma leitura maior.

A avaliação e o desfazer persistem o cartão alterado e o cabeçalho na mesma transação. A mídia permanece na base. A leitura verifica IDs antes de aplicar alterações. Gravações completas incorporam e removem os registros parciais. O cálculo do resumo ainda percorre os cartões do baralho alterado. A versão nativa mantém o armazenamento anterior.

A sessão indexa posições por baralho e confirma o ID após reordenações. O temporizador grava apenas o tempo a cada cinco segundos. Um identificador de checkpoint impede que um tempo antigo substitua o de outra sessão.

## Cadernos

O salvamento do índice registra título, favorito e vínculos. Páginas antigas sem resumo passam pela leitura anterior. O editor carrega a página selecionada. O histórico é consultado ao abrir versões, editar dados que precisam preservar anexos antigos, copiar, excluir com possibilidade de desfazer ou exportar. A busca por conteúdo lê as páginas do escopo pesquisado. Backups e estatísticas continuam lendo o conteúdo completo.

## Validação

Execute `flutter test test/study_incremental_test.dart test/srs_test.dart test/study_test.dart test/notebooks_test.dart` e `flutter test --platform chrome test/performance_storage_browser.dart`. Confira a retomada após fechar a PWA, a mídia do cartão após desfazer e a navegação entre páginas com histórico.
