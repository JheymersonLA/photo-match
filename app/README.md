# Photo Match

Aplicativo Flutter em português do Brasil para revisar a galeria de imagens. A interface usa o tema escuro e a fonte Urbanist de `mono_ds`. O app não tem servidor, conta, analytics ou envio de fotos. No iOS, o Fotos pode acessar o iCloud para fornecer a prévia solicitada.

## Preparação

Mantenha `app/` e `mono_ds/` lado a lado. O caminho no pubspec é `../mono_ds`. A validação local usou Flutter 3.50.4 estável e Dart 3.14.4. Na primeira compilação, permita acesso aos servidores de dependências.

Na raiz de `photo-match`, execute

```sh
cd app
flutter doctor -v
flutter pub get
flutter devices
```

### Android

1. Instale o Android Studio com o SDK Android e as ferramentas de linha de comando. Use o JDK do Android Studio. Instale as plataformas solicitadas pelo Gradle, inclusive a API 36 usada pelo plugin.
2. Aceite as licenças com `flutter doctor --android-licenses`. Inicie um emulador com imagens de teste ou conecte um celular com depuração USB. O mínimo é Android 11, API 30.
3. Execute `flutter run -d ID_DO_ANDROID`, substituindo o ID pelo valor de `flutter devices`. Para gerar um APK de desenvolvimento, use `flutter build apk --debug`.

O identificador inicial é `br.com.photomatch.photo_match`. Antes da distribuição, configure uma chave de produção. O template usa a assinatura de desenvolvimento.

### iOS

1. Em um Mac, instale Flutter, Xcode, as ferramentas de linha de comando e o runtime de simulador. O alvo do projeto é iOS 15 ou superior. Execute `flutter doctor -v` e resolva os requisitos locais indicados.
2. Em `app/`, execute `flutter pub get`. Para o simulador, rode `open -a Simulator`, adicione algumas imagens ao Fotos e consulte `flutter devices`.
3. Para usar um iPhone, abra `ios/Runner.xcworkspace` no Xcode. Em **Runner → Signing & Capabilities**, escolha sua equipe e ajuste o identificador `br.com.photomatch.photoMatch` se necessário. Habilite o modo de desenvolvedor no iPhone.
4. Execute `flutter run -d ID_DO_IOS` com o identificador do simulador ou iPhone. Para validar apenas a compilação do simulador, use `flutter build ios --simulator`.

## Como revisar

- Deslize para a esquerda para separar a foto na **Lixeira do app** ou para a direita para **Manter**. A camada vermelha à esquerda e a verde à direita ficam mais intensas com a distância do gesto. Se soltar antes do limite, a foto volta ao centro sem registrar uma decisão.
- Abaixo da foto, use a seta para **Desfazer**, o botão **Lixeira** para separar a foto ou **Manter** para guardá-la. Só é possível decidir depois de exibir a foto.
- Toque na foto para ampliar com dois dedos e conferir data, resolução e tamanho aproximado, quando disponíveis. Use **Revisar depois** para adiar a decisão sem alterar o histórico ou a galeria. No fim da fila, toque em **Rever pendentes**. Ao reabrir o app, as fotos adiadas voltam à fila normal.
- **Desfazer** recupera até 50 decisões, inclusive depois de reabrir o aplicativo. **Rever mantidas** reinicia as mantidas acessíveis e preserva a lixeira. Fotos puladas ficam pendentes durante a sessão.
- Toque no contador do topo para abrir a lixeira. Toque na foto para ver em tela cheia e ampliar. Use o círculo, o toque longo ou **Selecionar todas**. **Restaurar** devolve as selecionadas à fila de revisão.
- **Mover para a lixeira do celular** solicita confirmação ao sistema. No iOS, o destino é **Apagados Recentemente**. O espaço só é liberado ao esvaziar a lixeira do sistema. Com iCloud Fotos ativo, a exclusão se aplica a todos os dispositivos sincronizados.
- Com acesso limitado, o contador e as ações abrangem as fotos acessíveis. O app conserva os IDs fora da seleção. Use **Ampliar seleção** para recuperá-los. Se a última decisão estiver inacessível, o desfazer fica indisponível até a foto voltar a estar acessível ou a galeria ser reconciliada com acesso total.

## Implementação

- O ícone de abertura usa os recursos de `android/app/src/main/res` e o catálogo `ios/Runner/Assets.xcassets/AppIcon.appiconset`. O cabeçalho usa `assets/brand.png`. Recompile e instale a nova versão para atualizar o ícone na tela inicial do celular.
- `lib/gallery/` define a interface `Gallery` e o adaptador `DeviceGallery`. O álbum contém apenas imagens. O app sorteia índices sem reposição, busca páginas de metadados de 64 itens sob demanda e retém os IDs dessas páginas. Solicita prévias dimensionadas para o card atual e os três seguintes. A grade é construída sob demanda. O tamanho estimado usa `AssetEntity.fileSize` e é omitido se qualquer valor faltar.
- `lib/review/` concentra fila, desfazer e persistência. Cada decisão grava um JSON temporário, faz flush e substitui o arquivo privado antes de avançar. Os dados de revisão contêm apenas IDs. Android usa `noBackupFilesDir` e iOS usa Application Support com exclusão de backup. Limpar os dados do aplicativo perde as decisões locais.
- `lib/ui/` usa os componentes e tokens do pacote sem modificá-lo. O card usa `BoxFit.contain`. O app usa os tipos Material do SDK exigidos pelo `mono_ds` 0.1.0. Há duas exceções pontuais de depreciação para manter a compatibilidade de tema e localização com esse pacote.
- O canal `photo_match/local` consulta IDs em lote com MediaStore ou PhotoKit, obtém o diretório privado e auxilia na distinção de negativa permanente no Android. As consultas de IDs rodam fora da thread principal. Abrir, retomar ou receber uma mudança da galeria dispara reconciliação. A limpeza automática de IDs ausentes exige acesso total.

### Confirmação de exclusão

Versão fixada em [photo_manager 3.12.0](https://pub.dev/packages/photo_manager/versions/3.12.0). Antes de atualizar, revise `editor.dart`, `plugin.dart`, `PhotoManagerDeleteManager.kt`, `PMPlugin.m` e `PMManager.m`.

No Android o app só usa `PhotoManager.editor.android.moveToTrash`. O código nativo chama `MediaStore.createTrashRequest` e devolve os IDs solicitados com RESULT_OK ou uma lista vazia em caso de cancelamento. Para respeitar o [limite do MediaStore](https://developer.android.com/reference/android/provider/MediaStore#createTrashRequest(android.content.ContentResolver,%20java.util.Collection%3Candroid.net.Uri%3E,%20boolean)), seleções acima de 2.000 itens são divididas em lotes. Cada lote tem confirmação nativa própria. Cancelar interrompe os próximos lotes.

No iOS o app usa `PhotoManager.editor.deleteWithIds`. O plugin solicita a mudança ao PhotoKit e pode devolver os IDs de entrada em caso de sucesso ou uma lista vazia em caso de falha.

O app cruza os IDs acessíveis antes da operação com os retornados e verifica se cada um saiu da galeria ativa, com a mesma permissão. Uma foto que ainda aparece fica na lista. A confirmação depende das informações do sistema, sem um segundo diálogo do aplicativo. Os IDs confirmados saem também do histórico.

## Validação

```sh
flutter analyze
flutter test
```

O teste de persistência usa arquivos temporários reais. Os demais testes usam uma galeria falsa e incluem gestos, seleção, falha de carregamento, alterações externas, tamanho da fonte, negativas de acesso, restauração, cancelamento e sucesso parcial.

Nesta revisão, a análise estática passou sem apontamentos e os 23 testes passaram no Windows. Os testes de interface incluem a posição dos ícones, a intensidade das cores ao arrastar, o adiamento e a perda de acesso durante a visualização. Os recursos Android foram compilados e vinculados isoladamente com AAPT2. As dimensões e o formato RGB dos ícones iOS foram conferidos. A compilação completa e a execução desta revisão em simulador, emulador ou aparelho físico não foram verificadas.

Antes de distribuir, valide em Android e iOS com uma galeria de teste. Confira especialmente a seleção limitada no Android 14+ e no iOS, revogação nos Ajustes, fotos HEIC, panorâmicas, fotos muito altas, arquivos corrompidos, iCloud offline e online, reinício forçado, alteração da galeria fora do app e confirmação ou cancelamento na lixeira nativa. Use cópias descartáveis, em especial com sincronização ativa.

