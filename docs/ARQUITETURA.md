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
