# Arquitetura do ReadCon

A biblioteca Dart em `main.dart` reúne as telas e os modelos com `part`. O PWA mantém os dados no navegador. A revisão deste mapa pelo mantenedor está pendente.

## Modelos e arquivos

Em `models.dart`, `Book` referencia o documento por `storageId` e guarda progresso, imagens, anotações, destaques, áudio, traços de tinta e marcações. `Book.flashcards` faz parte do JSON do livro. Os baralhos de estudo são uma coleção separada. O leitor envia novos cartões à biblioteca por callback.

`FlashcardDeck` reúne modelos de frente e verso e uma lista de `BookFlashcard`. Cada cartão tem identidade, conteúdo básico ou cloze, tags, mídia, agendamento e histórico de notas. `FlashcardReview` registra o instante, a nota e o intervalo até a próxima revisão. O intercâmbio APKG usa `anki_apkg.dart`.

## Persistência e sincronização

Na Web, `PreferencesStore` usa Sembast sobre IndexedDB em `readcon-library-v1`. As chaves `books` e `flashcard_decks` contêm listas de strings JSON. `DocumentStorage` mantém os bytes em blocos separados. A biblioteca preserva entradas de baralho ilegíveis e bloqueia gravações quando a carga falha.

Em `library_page.dart`, a gravação incrementa `readcon_local_revision` e agenda sincronizações habilitadas. O backup inclui livros com bytes em base64, baralhos, entradas ilegíveis, preferências, metas, atividade e catálogos. Arquivo local, Google Drive e OneDrive usam o mesmo formato. A restauração recria os documentos e substitui as coleções locais. A versão do formato dos documentos é independente da versão dos dados de estudo.

## Estudo

`flashcards_page.dart` abre `StudyPage` com um baralho e um callback de persistência. Em `study_page.dart`, a fila usa IDs dos vencidos seguidos de até vinte novos, excluindo suspensos. Revelar a resposta não conta como revisão. Uma nota chama `scheduleReview`, que atualiza o vencimento, intervalo, facilidade e contadores. A fila avança depois da gravação. Em caso de erro, a tela recupera o cartão anterior.

Para conferir o fluxo na PWA, crie um cartão pelo leitor, revise, recarregue e exporte uma cópia. Restaure em outro perfil e compare o livro, a mídia, os cartões e os vencimentos.

## Verificação da fase 0

| Item | Implementação | Como verificar |
| --- | --- | --- |
| 0.1 | Mapa neste documento | Conferir o fluxo acima com o mantenedor. |
| 0.2 | `study_schema.dart` e `library_page.dart` aplicam a migração antes da leitura local e das três restaurações. | Restaurar um backup com `schema: 2` anterior à chave `schemaVersion`. Uma versão de estudo futura deve falhar. |
| 0.3 | `models.dart` e `flashcards_page.dart` preservam campos, template, estado FSRS e datas. | Editar um cartão antigo, salvar e conferir frente, verso e datas no JSON. |
| 0.4 | `FlashcardDeck` inclui pasta, tipo e configurações. | Conferir que um baralho antigo tem `parentId` nulo e configurações vazias. |
| 0.5 | `flashcard_repository.dart` centraliza leitura e gravação dos baralhos com seus cartões e revisões. As telas continuam editando os objetos em memória. | Carregar uma entrada corrompida junto de outra válida, salvar e conferir que ambas continuam armazenadas. |
| 0.6 | `models.dart` e `study_page.dart` registram duração em milissegundos e estados do agendamento. `FlashcardReview` é um alias de `ReviewLog`. | Responder uma vez, exportar o JSON e comparar os contadores em `before` e `after`. Revisões antigas podem não ter esses campos. |
| 0.7 | `.github/workflows/ci.yml` executa a suíte inteira, incluindo `test/study_test.dart`. | Rodar `flutter analyze --no-fatal-infos` e `flutter test`. Conferir o resultado do Actions no PR. |

A revisão do mantenedor e o resultado do CI remoto são condições para avançar. As fases 1 a 5 continuam pendentes.
