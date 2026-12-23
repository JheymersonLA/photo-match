import 'design.dart';

const gap = SizedBox(height: MonoSpace.sm, width: MonoSpace.sm);
const space = SizedBox(height: MonoSpace.lg);
const binIcon = Icons.delete_outline_rounded;
const keepIcon = Icons.check_rounded;
const undoIcon = Icons.undo_rounded;

String quantity(int n) => n == 1 ? '1 foto' : '$n fotos';

bool large(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(16) > 20 ||
    MediaQuery.sizeOf(context).width < 360;

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Image.asset(
        'assets/brand.png',
        width: MonoSpace.xl + MonoSpace.sm,
        height: MonoSpace.xl + MonoSpace.sm,
        excludeFromSemantics: true,
      ),
      const SizedBox(width: MonoSpace.xxs),
      Flexible(child: Text('Photo Match', style: context.type.titleLarge)),
    ],
  );
}

String formatBytes(int bytes) {
  final (factor, unit) = switch (bytes) {
    >= 1000000000 => (1000000000, 'GB'),
    >= 1000000 => (1000000, 'MB'),
    >= 1000 => (1000, 'KB'),
    _ => (1, 'B'),
  };
  final number = (bytes / factor).toStringAsFixed(1).replaceAll('.', ',');
  return '≈ $number $unit';
}

class Notice extends StatelessWidget {
  const Notice(
    this.icon,
    this.title,
    this.detail, {
    this.children = const [],
    this.error = false,
    super.key,
  });
  final IconData icon;
  final String title;
  final String detail;
  final List<Widget> children;
  final bool error;

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      padding: const EdgeInsets.all(MonoSpace.lg),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(MonoRadius.xl),
        border: error ? Border.all(color: context.colors.text, width: 2) : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Icon(icon, size: MonoSpace.xl),
          ),
          space,
          Text(title, style: context.type.headlineMedium),
          const SizedBox(height: MonoSpace.xs),
          Text(
            detail,
            style: context.type.bodyLarge!.copyWith(
              color: context.colors.textMuted,
            ),
          ),
          if (children.isNotEmpty) space,
          ...children,
        ],
      ),
    ),
  );
}

/// MonoButton uses a single line. Let the label wrap when it would be clipped.
class ActionButton extends StatelessWidget {
  const ActionButton(
    this.label,
    this.action, {
    this.icon,
    this.primary = false,
    super.key,
  });
  final String label;
  final VoidCallback? action;
  final IconData? icon;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (!large(context) && label.length < 25) {
      return MonoButton(
        label: label,
        icon: icon,
        expand: true,
        onPressed: action,
        variant: primary
            ? MonoButtonVariant.primary
            : MonoButtonVariant.secondary,
      );
    }
    final color = primary ? c.onInverse : c.text;
    return Semantics(
      button: true,
      enabled: action != null,
      child: Opacity(
        opacity: action == null ? .4 : 1,
        child: Material(
          color: primary ? c.inverse : c.background,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(MonoRadius.md),
            side: primary ? BorderSide.none : BorderSide(color: c.borderStrong),
          ),
          child: InkWell(
            onTap: action,
            child: Padding(
              padding: const EdgeInsets.all(MonoSpace.md),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: context.type.labelLarge!.copyWith(color: color),
                    ),
                  ),
                  if (icon != null) ...[gap, Icon(icon, color: color)],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ProgressView extends StatelessWidget {
  const ProgressView({this.progress, super.key});
  final double? progress;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircularProgressIndicator(
          value: progress == 0 ? null : progress,
          color: context.colors.text,
          backgroundColor: context.colors.border,
          strokeWidth: 2,
        ),
        gap,
        Text(
          progress == null
              ? 'Carregando…'
              : 'iCloud · ${(progress! * 100).round()}%',
          style: context.type.bodyMedium,
        ),
      ],
    ),
  );
}
