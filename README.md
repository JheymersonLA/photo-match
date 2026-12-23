# Photo Match

Aplicativo Flutter para revisar fotos da galeria no próprio dispositivo. O app usa o pacote local `mono_ds`, incluído neste repositório como dependência necessária.

## Iniciar o projeto

Instale o [Flutter](https://docs.flutter.dev/get-started/install) e configure o SDK da plataforma que deseja executar. Na primeira vez, no terminal a partir da raiz do repositório:

```sh
cd app
flutter doctor -v
flutter pub get
flutter devices
flutter run -d ID_DO_DISPOSITIVO
```

Substitua `ID_DO_DISPOSITIVO` por um identificador listado por `flutter devices`. Para iniciar sem escolher um dispositivo explicitamente, use `flutter run`.

No Android, é necessário instalar Android Studio, o SDK e as licenças Android (`flutter doctor --android-licenses`); use um emulador ou conecte um aparelho com depuração USB. Para iOS, use um Mac com Xcode e um simulador ou iPhone configurado. Os requisitos completos, inclusive permissões e como executar em cada plataforma, estão em [app/README.md](app/README.md).

Para validar o código:

```sh
cd app
flutter analyze
flutter test
```
