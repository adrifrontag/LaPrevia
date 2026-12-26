import 'package:flutter/material.dart';
import '../theme/previa_theme.dart';
import 'printed_cards.dart';
import 'tactile_controls.dart';

Future<bool> showPrintedConfirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'CONFIRMAR',
  String cancelLabel = 'CANCELAR',
  TactileVariant confirmVariant = TactileVariant.danger,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black54,
    builder: (ctx) {
      final p = PreviaThemeScope.of(ctx);
      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: NotchedTicketCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StarTitle(text: title, fontSize: 21),
                const SizedBox(height: 10),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: PreviaTypography.body(p.cardText, size: 14.5),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: TactileButton(
                        label: cancelLabel,
                        variant: TactileVariant.secondary,
                        height: 44,
                        fontSize: 16,
                        onPressed: () => Navigator.of(ctx).pop(false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TactileButton(
                        label: confirmLabel,
                        variant: confirmVariant,
                        height: 44,
                        fontSize: 16,
                        onPressed: () => Navigator.of(ctx).pop(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return result == true;
}

Future<T?> showPrintedSheetDialog<T>(
  BuildContext context, {
  required Widget Function(BuildContext dialogContext) builder,
}) {
  return showDialog<T>(
    context: context,
    barrierColor: Colors.black54,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400, maxHeight: 620),
        child: NotchedTicketCard(
          padding: const EdgeInsets.all(18),
          child: builder(ctx),
        ),
      ),
    ),
  );
}

class PrintedToastOverlay extends StatelessWidget {
  const PrintedToastOverlay({
    super.key,
    required this.message,
    required this.isError,
    required this.onDismiss,
  });

  final String message;
  final bool isError;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    final bg = isError ? p.danger : p.card;
    final fg = isError ? p.dangerInk : p.cardText;

    return GestureDetector(
      onTap: onDismiss,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.border, width: 2.5),
          boxShadow: [
            BoxShadow(color: p.shadow, offset: const Offset(3, 3)),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isError ? p.dangerInk : p.primary,
                border: Border.all(color: p.border, width: 1.5),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: PreviaTypography.body(fg, size: 13.5, weight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'OK',
              style: PreviaTypography.display(fg, size: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class HydrationBanner extends StatelessWidget {
  const HydrationBanner({super.key, required this.onDismiss});
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 8, 14, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.border, width: 2.2),
        boxShadow: [
          BoxShadow(color: p.shadow, offset: const Offset(2, 2)),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.water_drop_outlined, size: 20, color: p.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Pausa de agua · Tómate un vaso entre rondas para seguir fresco.',
              style: PreviaTypography.body(p.cardText, size: 12.5, weight: FontWeight.w500),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onDismiss,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: p.primary,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: p.border, width: 1.5),
              ),
              child: Text(
                'LISTO',
                style: PreviaTypography.display(p.primaryInk, size: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
