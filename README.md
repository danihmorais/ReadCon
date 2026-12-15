# ReadCon

[![Build por tag](https://github.com/danihmorais/ReadCon/actions/workflows/release.yml/badge.svg?event=push)](https://github.com/danihmorais/ReadCon/actions/workflows/release.yml)
[![Release publicada/atualizada](https://github.com/danihmorais/ReadCon/actions/workflows/release.yml/badge.svg?event=release)](https://github.com/danihmorais/ReadCon/actions/workflows/release.yml)
[![Build manual](https://github.com/danihmorais/ReadCon/actions/workflows/release.yml/badge.svg?event=workflow_dispatch)](https://github.com/danihmorais/ReadCon/actions/workflows/release.yml)

Aplicativo Flutter com builds para Android, Windows x64 e iOS. Website: https://danihmorais.github.io/ReadCon/. O APK universal e o pacote Windows x64 são publicados nas GitHub Releases.

## Recursos

- Biblioteca local, busca de títulos, progresso, meta diária, sequência de dias de leitura e estatísticas.
- Importação e leitura de TXT, Markdown, HTML, EPUB, PDF e CBZ. Converte MOBI, AZW/AZW3, FB2, DOCX, ODT e RTF em EPUB refluível.
- Marca-texto em texto selecionável de livros e EPUB, com quatro cores, notas, persistência, lista de marcações e remoção.
- No PDF, a seleção usa os limites reais dos fragmentos de texto. O ReadCon grava o destaque como conteúdo de imagem no próprio PDF, mantendo a posição quando o arquivo é aberto em outros leitores.
- Inserção de imagens PNG e JPEG em páginas PDF por seleção de arquivo, com proporção preservada; não há captura por webcam.
- Notas de áudio por página, com gravações AAC de até 90 segundos e 6 MB, reprodução e exclusão. As notas são incluídas na sincronização privada do Google Drive e ficam disponíveis nos dispositivos conectados à mesma conta.
- Paleta de marcação com caneta, marca-texto livre, borracha, seleção, linhas, setas, polilinhas, retângulos, elipses, polígonos, nuvens, notas, chamadas, pins, carimbos e assinaturas desenhadas. As marcações são persistidas e incorporadas ao PDF como imagens; também são exibidas e salvas junto aos outros livros.
- API Dart nativa para criar, consultar, selecionar, copiar e remover marcações, editar conteúdo/autoria/aparência, gerenciar quadras de texto, respostas, flags e camadas. Traços de caneta usam filtragem de pontos e suavização locais.
- Sublinhado, sublinhado ondulado e tachado em trechos selecionados de PDFs; limpeza das marcações de texto da página; hyperlinks anotados e abertos pela ferramenta de seleção.
- Marcadores de página por livro, captura da página visível em PNG, ferramentas de medição com escala calibrável por página (comprimento, perímetro, área e volume).
- A ferramenta de redação remove conteúdo da região da página com o mecanismo nativo e exporta uma nova cópia após confirmação; o livro original da biblioteca não é alterado. Não remove automaticamente outras ocorrências, metadados ou anexos: revise a cópia antes de compartilhá-la. O relatório informa quantos glifos, imagens e caminhos foram removidos ou modificados.
- Pesquisa global de marcações, trechos grifados e notas em todos os livros da biblioteca.
- Sincronização com Google Drive: cópia automática após alterações e sincronização manual, com detecção de conflito entre versões local e remota.
- Preferências visuais persistentes e sincronizadas pelo Google Drive: tema do app (sistema/claro/escuro), fonte e tamanho do leitor, espaçamento, fundos de página, cor de destaque e atalhos reordenáveis da barra.
- Localização inicial em português e inglês para a biblioteca, personalização visual, busca/tradução e controles principais do leitor; os arquivos ARB permitem acrescentar outros idiomas e ampliar as strings traduzidas.
- Busca no livro aceita palavras e expressões; a tradução no dispositivo funciona no Android e iOS para uma palavra ou trecho selecionado, com escolha de idioma.
- Escrita livre com S Pen ou caneta compatível, vinculada às páginas para acompanhar rolagem e zoom; em PDF, os traços são incorporados ao arquivo. Toques do dedo viram a página durante a escrita.
- Inserção de texto digitado em um ponto escolhido da página, com persistência e opção de exclusão; no PDF, o texto é incorporado ao arquivo.
- Lista unificada para consultar e excluir marcações, escrita e textos inseridos, atualizando o PDF imediatamente.
- Notas por livro, flashcards criados a partir de trechos e revisão interativa.
- Leitura em voz alta do sistema, velocidade ajustável e temporizador de parada. No Windows usa as vozes instaladas no próprio sistema; no iOS usa a síntese de voz nativa.
- Tradução offline no dispositivo: português ↔ inglês no Windows, Android e iOS, com modelos Mozilla MPL-2.0 baixados sob demanda das GitHub Releases e mantidos localmente. Outras línguas continuam disponíveis no Android/iOS pelos modelos locais do ML Kit. O texto selecionado nunca é enviado a um serviço de tradução. O OCR de páginas CBZ é local: ML Kit no Android e Windows.Media.Ocr no Windows, usando idiomas OCR instalados e preferidos no Windows. O Windows baixa e gerencia os pacotes de OCR; o ReadCon não os inclui nem mantém cópias próprias, e processa a imagem em memória sem enviá-la pela rede. O app também oferece tema escuro/sépia.
- Salvar artigos/capítulos por URL para leitura offline e catálogos OPDS com download de aquisições.
- Exportar/restaurar biblioteca, incluindo arquivos, marca-textos, imagens inseridas, traços de caneta, textos digitados, notas, flashcards, progresso e estatísticas.
- Lembrete diário configurável por notificação local no Android e iOS; o iOS solicita autorização quando o usuário cria o lembrete.
- Verificação automática de atualizações no GitHub a cada 24 horas, verificação manual, aviso com notas da versão e abertura do download do APK publicado em Releases.


## CI e publicação

A CI em pull requests e alterações na `main` executa `flutter analyze`, `flutter test` e compila Windows x64 e iOS sem assinatura em runners apropriados. A verificação iOS não publica nem assina o app. A publicação compila o APK universal assinado e o pacote Windows x64 quando uma tag `vMAJOR.MINOR.PATCH` é criada, uma Release é publicada/editada ou o workflow é iniciado manualmente pelo GitHub Actions. O pacote Windows é distribuído como `readcon-windows-x64.zip`; extraia o ZIP e execute `readcon.exe` sem separar os arquivos incluídos. O cache do Gradle reduz o tempo de builds Android subsequentes.

## Atualizações pelo GitHub

O aplicativo consulta a Release estável mais recente do repositório. A verificação automática ocorre, no máximo, uma vez a cada 24 horas; também é possível abrir o menu **Cópias, sincronização e atualizações** e escolher **Verificar atualizações**. Quando existe uma versão mais nova, o ReadCon mostra a versão instalada, a versão disponível e as notas. Se a Release tiver um único APK anexado, o botão **Baixar APK** abre o download direto; caso contrário, abre a página da Release.

### Preparar a assinatura dos APKs

O Android só aceita uma atualização sobre uma instalação existente quando o APK novo é assinado com a mesma chave da instalação atual. O workflow de Release usa uma chave persistente guardada nos Secrets do GitHub. Para manter as instalações feitas com o APK de desenvolvimento local, use o mesmo arquivo `.android/debug.keystore` da máquina que gerou o APK instalado.

No PowerShell, gere o conteúdo Base64 da chave:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\.android\debug.keystore"))
```

No repositório, abra **Settings → Secrets and variables → Actions** e cadastre:

| Secret | Valor |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | Resultado Base64 do comando acima |
| `ANDROID_KEYSTORE_PASSWORD` | `android` para a chave debug padrão |
| `ANDROID_KEY_ALIAS` | `androiddebugkey` para a chave debug padrão |
| `ANDROID_KEY_PASSWORD` | `android` para a chave debug padrão |

Mantenha a chave privada em local seguro; não a adicione ao Git. Caso a instalação atual tenha sido assinada com outra chave, use essa chave em vez da debug padrão. Se a assinatura não corresponder, será necessário desinstalar a versão anterior antes de instalar a primeira versão assinada com a nova chave.

### Publicar uma versão

Depois de configurar os Secrets, publique uma tag SemVer estável no formato `vMAJOR.MINOR.PATCH`. Exemplo:

```sh
git tag v1.0.1
git push origin v1.0.1
```

A CI já executa a análise estática e os testes antes do merge. O workflow de Release não repete essas verificações: gera o APK com o número de versão e código de versão derivados da tag, empacota os modelos PT↔EN com a licença e publica-os junto ao `app-release.apk` e ao pacote Windows. Os modelos são obtidos do registro oficial Mozilla e verificados por MD5 da origem durante a criação do Release; o aplicativo valida também o SHA-256 do arquivo baixado conforme o digest publicado pelo GitHub. O código de versão é crescente para que o Android reconheça o APK como atualização. O aplicativo consulta essa Release para obter os modelos.


## Sincronização com Google Drive

No menu **Cópias, sincronização e atualizações**, escolha **Sincronizar Google Drive**. No Android, selecione a conta Google na tela do sistema. No Windows, o ReadCon abre o navegador padrão e conclui a autorização por um endereço loopback local com PKCE; o token de renovação é guardado no armazenamento seguro do Windows. O Windows exige um OAuth Client ID do tipo **Desktop app** próprio do aplicativo (o cliente Web do Android não é reutilizado). Habilite a Google Drive API no projeto Google Cloud e cadastre `GOOGLE_OAUTH_DESKTOP_CLIENT_ID` em **Settings → Secrets and variables → Actions → Variables**. Para Android e iOS, o `serverClientId` é o cliente OAuth do tipo **Web**, definido em `GOOGLE_OAUTH_WEB_CLIENT_ID` (também em Repository Variables). O cliente OAuth **Android** não é passado ao Flutter: o Google Sign-In o identifica pela combinação do `applicationId` e do certificado SHA-1 cadastrado no Google Cloud. Portanto, não é necessário criar uma variável `GOOGLE_OAUTH_ANDROID_CLIENT_ID`.

```powershell
flutter build windows --dart-define="GOOGLE_OAUTH_DESKTOP_CLIENT_ID=<CLIENT_ID_DESKTOP>"
```

Para compilar Android com sincronização Google Drive, informe também:

```powershell
flutter build apk --dart-define="GOOGLE_OAUTH_WEB_CLIENT_ID=<CLIENT_ID_WEB>"
```

O ID de cliente é público, mas não adicione client secrets nem tokens ao repositório. A autorização solicita somente o escopo privado `drive.appdata`.

No iOS, o plugin Google Sign-In também exige um OAuth Client ID do tipo **iOS** associado ao Bundle ID final. Cadastre `GOOGLE_OAUTH_IOS_CLIENT_ID` e `GOOGLE_OAUTH_IOS_REVERSED_CLIENT_ID` em Repository Variables, usando os valores `CLIENT_ID` e `REVERSED_CLIENT_ID` da configuração `GoogleService-Info.plist`. A CI injeta esses valores no `Info.plist` durante a compilação; não adicione o arquivo `GoogleService-Info.plist` ao Git. O cliente Web permanece necessário como `serverClientId`.

A sincronização utiliza uma pasta privada do aplicativo no Drive. O arquivo de cópia não aparece na listagem comum do Google Drive; ele é acessado pelo ReadCon nos dispositivos que utilizam a mesma conta Google.

As preferências de aparência e idioma também são incluídas nos backups. Ao usar um backup antigo sem esse campo, as preferências atuais são mantidas.

## Limites

- O marca-texto no PDF depende de texto selecionável. PDFs digitalizados sem camada de texto não permitem selecionar e grifar palavras.
- As imagens adicionadas diretamente ao PDF aceitam PNG e JPEG e são posicionadas no centro da página atual; são selecionadas em arquivo, sem webcam.
- As ferramentas usam código Dart e o mecanismo PDF nativo já utilizado pelo app; nenhum export ou módulo WASM do Drawboard é integrado.
- Marcações visuais antigas do tipo tarja continuam sendo apenas visuais. A ferramenta **Redigir com segurança** aplica remoção permanente da região selecionada somente à cópia exportada; revise o PDF resultante, pois outras ocorrências, metadados e anexos não são removidos automaticamente.
- Notas de áudio são incluídas nos backups do Google Drive. Backups antigos sem notas de áudio preservam as notas locais correspondentes durante a restauração.
- A pasta privada do aplicativo é separada dos arquivos comuns do Drive; o backup não aparece na listagem normal de arquivos do usuário.
- O tamanho do backup depende do volume de livros e imagens armazenados na biblioteca.

## Compilar

Requer Flutter instalado. Para Android, configure também Java e Android SDK; o aplicativo requer Android 9 (API 28) ou posterior devido ao requisito nativo de `mariannmt_wrapper`. Para Windows, use Windows x64, Visual Studio 2022 com a carga de trabalho **Desenvolvimento para desktop com C++**, Windows SDK e o modo de desenvolvedor do Windows (necessário para links simbólicos dos plugins). O OCR usa os pacotes de reconhecimento de texto instalados no Windows: adicione um idioma em **Configurações → Hora e idioma → Idioma e região → Opções de idioma** e selecione-o entre os idiomas preferidos do usuário. Vozes de TTS também são as instaladas pelo Windows.

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release
flutter build windows --release
```

No Windows, PDF é renderizado por `pdfrx`/PDFium e as inserções, marcações e redação segura usam o motor nativo Windows do `pdf_manipulator`; a redação modifica uma cópia exportada e o relatório do motor precisa ser revisado. O OCR usa a API local Windows.Media.Ocr, o TTS usa as vozes do sistema, imagens são escolhidas de arquivos e a sincronização Google Drive usa OAuth Desktop + PKCE. A tradução PT↔EN usa `mariannmt_wrapper` localmente com modelos Mozilla baixados das GitHub Releases; a primeira utilização requer conexão para baixar o modelo do sentido escolhido.

O build Windows exige links simbólicos para os plugins. Se a compilação local informar que eles não estão disponíveis, habilite o **Modo de desenvolvedor** nas configurações do Windows e tente novamente.

As fontes nativas vendorizadas incluem caminhos longos. No Windows, mantenha o checkout em um caminho curto (por exemplo, `C:\src\ReadCon`) e use um cache Pub curto antes de resolver as dependências:

```powershell
$env:PUB_CACHE = 'C:\pub'
flutter pub get
```

### Preparação para iOS

O scaffold iOS do Flutter está incluído e a CI executa `flutter build ios --simulator --debug` em macOS; isso verifica compilação, não representa paridade funcional nem publica o app. Para builds locais, use macOS com Xcode, Xcode Command Line Tools e CocoaPods instalados. Instalação em dispositivo exige um Bundle ID exclusivo e configuração de equipe/certificados no Xcode; distribuição requer a conta e os acordos do Apple Developer Program. Nenhuma assinatura ou publicação na App Store está configurada.

Os plugins de Google Sign-In, ML Kit OCR/tradução, `mariannmt_wrapper`, seleção de arquivos, TTS, áudio, armazenamento seguro, notificações e motores PDF declaram suporte iOS; o alvo inicial do scaffold é iOS 15. O `Info.plist` já descreve o uso opcional do microfone para notas de áudio e reserva as chaves de URL necessárias ao Google Sign-In. Antes de testar Drive, configure os dois build settings de OAuth iOS acima e o Bundle ID correspondente no Google Cloud. O fluxo de atualização que baixa APKs não se aplica ao iOS; atualizações iOS precisam ser distribuídas separadamente (por exemplo, TestFlight/App Store), ainda não configurado. A tradução PT↔EN iOS usa o runtime local e os arquivos de modelo publicados nas GitHub Releases, baixados sob demanda; outras línguas continuam usando os modelos locais do ML Kit. Não há fallback de tradução pela nuvem.