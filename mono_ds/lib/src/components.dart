import 'package:flutter/material.dart';

import 'icons.dart';
import 'tokens.dart';

/// Base clicável com ripple, foco de teclado e semântica.
class _Tappable extends StatelessWidget {
  const _Tappable({
    required this.child,
    required this.onTap,
    required this.color,
    this.radius = MonoRadius.md,
    this.border,
    this.selected,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final double radius;
  final Color? border;
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: selected,
      child: Material(
        color: color,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: border == null ? BorderSide.none : BorderSide(color: border!),
        ),
        child: InkWell(onTap: onTap, child: child),
      ),
    );
  }
}

enum MonoButtonVariant { primary, secondary, ghost }

class MonoButton extends StatelessWidget {
  const MonoButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = MonoButtonVariant.primary,
    this.expand = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final MonoButtonVariant variant;

  /// Ocupa a largura toda, com o ícone na ponta direita ("Generate").
  final bool expand;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final primary = variant == MonoButtonVariant.primary;
    final fg = primary ? c.onInverse : c.text;
    final trailing = loading
        ? SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        : icon == null
            ? null
            : Icon(icon, color: fg);

    return Opacity(
      opacity: onPressed == null && !loading ? 0.4 : 1,
      child: _Tappable(
        onTap: loading ? null : onPressed,
        color: primary ? c.inverse : Colors.transparent,
        border: variant == MonoButtonVariant.secondary ? c.borderStrong : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: MonoSpace.md),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: expand
                  ? MainAxisAlignment.spaceBetween
                  : MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: context.type.labelLarge!.copyWith(color: fg),
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: MonoSpace.sm),
                  trailing,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão circular (barra lateral e ferramentas).
class MonoIconButton extends StatelessWidget {
  const MonoIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
  });

  final IconData icon;
  final String label; // tooltip e leitor de tela
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tooltip(
      message: label,
      child: _Tappable(
        onTap: onPressed,
        selected: selected,
        radius: MonoRadius.full,
        color: selected ? c.inverse : Colors.transparent,
        border: selected ? null : c.borderStrong,
        child: SizedBox.square(
          dimension: 48,
          child: Icon(icon, color: selected ? c.onInverse : c.text),
        ),
      ),
    );
  }
}

/// Aba ou filtro em formato de pílula ("Image", "Video", "9:16").
class MonoPill extends StatelessWidget {
  const MonoPill({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.selected = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = selected ? c.onInverse : c.text;
    return _Tappable(
      onTap: onTap,
      selected: selected,
      radius: MonoRadius.full,
      color: selected ? c.inverse : Colors.transparent,
      border: selected ? null : c.borderStrong,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: MonoSpace.md),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: MonoSpace.xs),
              ],
              Text(label, style: context.type.labelMedium!.copyWith(color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Alternância entre opções curtas ("Prompt | Visual").
class MonoSegmented extends StatelessWidget {
  const MonoSegmented({
    super.key,
    required this.options,
    required this.index,
    required this.onChanged,
  });

  final List<String> options;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(MonoSpace.xxs),
      decoration: BoxDecoration(
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(MonoRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < options.length; i++)
            _Tappable(
              onTap: () => onChanged(i),
              selected: i == index,
              radius: MonoRadius.full,
              color: i == index ? c.surfaceHigh : Colors.transparent,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: MonoSpace.md,
                  vertical: MonoSpace.sm,
                ),
                child: Text(
                  options[i],
                  style: context.type.labelMedium!.copyWith(
                    color: i == index ? c.text : c.textMuted,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class MonoCard extends StatelessWidget {
  const MonoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(MonoSpace.md),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(MonoRadius.lg),
      ),
      child: child,
    );
  }
}

/// Linha de opção ("Model >", "Style >").
class MonoOptionTile extends StatelessWidget {
  const MonoOptionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.value,
  });

  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _Tappable(
      onTap: onTap,
      color: c.surface,
      child: Padding(
        padding: const EdgeInsets.all(MonoSpace.md),
        child: Row(
          children: [
            Icon(icon),
            const SizedBox(width: MonoSpace.sm),
            Expanded(child: Text(label, style: context.type.bodyLarge)),
            if (value != null)
              Text(
                value!,
                style: context.type.bodyMedium!.copyWith(color: c.textMuted),
              ),
            const Icon(MonoIcons.next),
          ],
        ),
      ),
    );
  }
}

/// Contador "- 8 +".
class MonoStepper extends StatelessWidget {
  const MonoStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = 8,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;

  @override
  Widget build(BuildContext context) {
    return MonoCard(
      padding: const EdgeInsets.all(MonoSpace.xxs),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Diminuir',
            onPressed: value > min ? () => onChanged(value - 1) : null,
            icon: const Icon(MonoIcons.remove),
          ),
          SizedBox(
            width: 28,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: context.type.labelLarge,
            ),
          ),
          IconButton(
            tooltip: 'Aumentar',
            onPressed: value < max ? () => onChanged(value + 1) : null,
            icon: const Icon(MonoIcons.add),
          ),
        ],
      ),
    );
  }
}

/// Campo de prompt com rodapé livre (toggle, botão de enviar etc.).
class MonoPromptField extends StatelessWidget {
  const MonoPromptField({
    super.key,
    this.controller,
    this.hint = 'Descreva sua imagem',
    this.footer,
    this.errorText,
    this.minLines = 4,
  });

  final TextEditingController? controller;
  final String hint;
  final Widget? footer;
  final String? errorText;
  final int minLines;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(MonoSpace.md),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(MonoRadius.lg),
        border: errorText == null ? null : Border.all(color: c.text, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: controller,
            minLines: minLines,
            maxLines: 8,
            style: context.type.bodyLarge,
            cursorColor: c.text,
            decoration: InputDecoration(
              hintText: hint,
              filled: false,
              isCollapsed: true,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
          if (errorText != null) ...[
            const SizedBox(height: MonoSpace.xs),
            Row(
              children: [
                const Icon(MonoIcons.error, size: 16),
                const SizedBox(width: MonoSpace.xs),
                Expanded(
                  child: Text(errorText!, style: context.type.bodyMedium),
                ),
              ],
            ),
          ],
          if (footer != null) ...[
            const SizedBox(height: MonoSpace.sm),
            footer!,
          ],
        ],
      ),
    );
  }
}

/// Miniatura ou imagem principal. Sem [image], mostra o estado "Gerando...".
class MonoImageTile extends StatelessWidget {
  const MonoImageTile({
    super.key,
    this.image,
    this.semanticLabel,
    this.onTap,
    this.radius = MonoRadius.lg,
  });

  final ImageProvider? image;
  final String? semanticLabel;
  final VoidCallback? onTap;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: semanticLabel,
      image: image != null,
      child: Material(
        color: c.surface,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(radius),
        child: image == null
            ? InkWell(
                onTap: onTap,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(MonoIcons.sparkle, size: 32),
                      const SizedBox(height: MonoSpace.xs),
                      Text('Gerando...', style: context.type.bodyMedium),
                    ],
                  ),
                ),
              )
            : Ink.image(
                image: image!,
                fit: BoxFit.cover,
                child: InkWell(onTap: onTap),
              ),
      ),
    );
  }
}
