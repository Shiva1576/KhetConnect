// File: frontend/lib/widgets/big_button.dart
import 'package:flutter/material.dart';

/// Large primary button (64 px tall via the theme) with an icon and a loading state.
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final child = loading
        ? SizedBox(
      width: 28,
      height: 28,
      child: CircularProgressIndicator(
        strokeWidth: 3,
        color: Theme.of(context).colorScheme.onPrimary,
      ),
    )
        : Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[Icon(icon, size: 28), const SizedBox(width: 12)],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    return FilledButton(onPressed: enabled ? onPressed : null, child: child);
  }
}