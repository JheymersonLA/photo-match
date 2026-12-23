# mono_ds

Design system monocromático para Flutter (3.22+), com tema escuro e claro.

## Rodar o exemplo

    cd example
    flutter create .   # gera as pastas de plataforma
    flutter run

## Usar no app

    # pubspec.yaml
    dependencies:
      mono_ds:
        path: ../mono_ds

    MaterialApp(theme: MonoTheme.light, darkTheme: MonoTheme.dark)

## Tokens

| Grupo | Valores |
|---|---|
| Tipografia (Urbanist) | 46, 32, 22, 16, 14, 12 |
| Espaçamento | 4, 8, 12, 16, 24, 32 |
| Raio | 10, 14, 20, 28, pílula |
| Cores | `context.colors`: background, surface, surfaceHigh, border, borderStrong, text, textMuted, inverse, onInverse |

## Componentes

MonoButton, MonoIconButton, MonoPill, MonoSegmented, MonoCard, MonoOptionTile,
MonoStepper, MonoPromptField, MonoImageTile. Ícones em `MonoIcons`.

## Regras sem cor

- Seleção e ação principal: inversão (fundo branco no escuro, preto no claro).
- Erro: borda de 2 px, ícone e texto. Nunca só a borda.
- Uma ação primária por tela.
- `border` é só decorativo; contorno de controle usa `borderStrong`.

A fonte Urbanist é distribuída sob a licença OFL (`fonts/OFL.txt`).
