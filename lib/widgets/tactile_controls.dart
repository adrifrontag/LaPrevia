import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/sound_service.dart';
import '../theme/previa_theme.dart';
import 'ink_icons.dart';

enum TactileVariant { primary, secondary, danger, success }

class TactileButton extends StatefulWidget {
  const TactileButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = TactileVariant.primary,
    this.leading,
    this.height = 48,
    this.fontSize = 19,
    this.expand = true,
    this.disabled = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final TactileVariant variant;
  final Widget? leading;
  final double height;
  final double fontSize;
  final bool expand;
  final bool disabled;

  @override
  State<TactileButton> createState() => _TactileButtonState();
}

class _TactileButtonState extends State<TactileButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    final isDisabled = widget.disabled || widget.onPressed == null;

    Color bg;
    Color fg;
    switch (widget.variant) {
      case TactileVariant.primary:
        bg = p.primary;
        fg = p.primaryInk;
        break;
      case TactileVariant.secondary:
        bg = p.card;
        fg = p.cardText;
        break;
      case TactileVariant.danger:
        bg = p.danger;
        fg = p.dangerInk;
        break;
      case TactileVariant.success:
        bg = p.success;
        fg = p.successInk;
        break;
    }

    if (isDisabled) {
      bg = p.cardAlt;
      fg = p.mutedText;
    }

    final child = AnimatedContainer(
      duration: const Duration(milliseconds: 60),
      height: widget.height,
      width: widget.expand ? double.infinity : null,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      transform: Matrix4.translationValues(
        _pressed && !isDisabled ? 2.0 : 0.0,
        _pressed && !isDisabled ? 2.0 : 0.0,
        0,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.border, width: 2.5),
        boxShadow: isDisabled
            ? null
            : [
                BoxShadow(
                  color: p.shadow,
                  offset: _pressed ? const Offset(1, 1) : const Offset(3, 3),
                ),
              ],
      ),
      child: Row(
        mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.leading != null) ...[
            widget.leading!,
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: PreviaTypography.display(
                fg,
                size: widget.fontSize,
                letterSpacing: 0.9,
              ),
            ),
          ),
        ],
      ),
    );

    return GestureDetector(
      onTapDown: isDisabled ? null : (_) => setState(() => _pressed = true),
      onTapUp: isDisabled
          ? null
          : (_) {
              setState(() => _pressed = false);
              SoundService.instance.play(PreviaSfx.tap);
              widget.onPressed?.call();
            },
      onTapCancel: () => setState(() => _pressed = false),
      child: child,
    );
  }
}

class TactileInput extends StatefulWidget {
  const TactileInput({
    super.key,
    required this.label,
    required this.controller,
    this.hintText,
    this.obscureText = false,
    this.keyboardType,
    this.maxLength,
    this.errorText,
    this.monospace = false,
    this.textAlign = TextAlign.start,
    this.textCapitalization = TextCapitalization.none,
    this.onSubmitted,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final int? maxLength;
  final String? errorText;
  final bool monospace;
  final TextAlign textAlign;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;

  @override
  State<TactileInput> createState() => _TactileInputState();
}

class _TactileInputState extends State<TactileInput> {
  late bool _obscure;

  @override
  void initState() {
    super.initState();
    _obscure = widget.obscureText;
  }

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: PreviaTypography.display(
            p.cardText,
            size: 13.5,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 5),
        Container(
          decoration: BoxDecoration(
            color: p.inputBg,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: widget.errorText != null ? p.danger : p.border,
              width: 2.2,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  obscureText: _obscure,
                  keyboardType: widget.keyboardType,
                  maxLength: widget.maxLength,
                  textAlign: widget.textAlign,
                  textCapitalization: widget.textCapitalization,
                  onSubmitted: widget.onSubmitted,
                  onChanged: widget.onChanged,
                  style: widget.monospace
                      ? PreviaTypography.mono(p.cardText, size: 20, letterSpacing: 3.0)
                      : PreviaTypography.body(p.cardText, size: 15, weight: FontWeight.w500),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: widget.hintText,
                    hintStyle: widget.monospace
                        ? PreviaTypography.mono(p.mutedText.withValues(alpha: 0.6), size: 18)
                        : PreviaTypography.body(p.mutedText.withValues(alpha: 0.75), size: 14),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  ),
                ),
              ),
              if (widget.obscureText)
                GestureDetector(
                  onTap: () => setState(() => _obscure = !_obscure),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text(
                      _obscure ? 'VER' : 'OCULTAR',
                      style: PreviaTypography.display(p.mutedText, size: 12),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (widget.errorText != null) ...[
          const SizedBox(height: 4),
          Text(
            widget.errorText!,
            style: PreviaTypography.body(p.danger, size: 12.5, weight: FontWeight.w600),
          ),
        ],
      ],
    );
  }
}

class TactileSwitch extends StatelessWidget {
  const TactileSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return GestureDetector(
      onTap: () {
        SoundService.instance.play(PreviaSfx.tap);
        onChanged(!value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: 50,
        height: 28,
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          color: value ? p.success : p.cardAlt,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.border, width: 2.2),
        ),
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 19,
          height: 19,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p.paperProp,
            border: Border.all(color: p.border, width: 2.0),
          ),
        ),
      ),
    );
  }
}

class TactileSegmented<T> extends StatelessWidget {
  const TactileSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.activeColor,
    this.activeTextColor,
  });

  final List<({T value, String label})> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final Color? activeColor;
  final Color? activeTextColor;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.inputBg,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: p.border, width: 2.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          for (int i = 0; i < options.length; i++) ...[
            if (i > 0)
              Container(width: 2.0, height: 38, color: p.border),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  SoundService.instance.play(PreviaSfx.tap);
                  onSelected(options[i].value);
                },
                child: Container(
                  height: 38,
                  color: options[i].value == selected
                      ? (activeColor ?? p.primary)
                      : Colors.transparent,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    options[i].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PreviaTypography.display(
                      options[i].value == selected
                          ? (activeTextColor ?? p.primaryInk)
                          : p.cardText,
                      size: 14.5,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class AvatarCoasterPicker extends StatelessWidget {
  const AvatarCoasterPicker({
    super.key,
    required this.selected,
    required this.onSelected,
    this.coasterSize = 54,
  });

  final AvatarId selected;
  final ValueChanged<AvatarId> onSelected;
  final double coasterSize;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 16,
      runSpacing: 12,
      children: AvatarId.values.map((avatar) {
        final isSelected = avatar == selected;
        return GestureDetector(
          onTap: () {
            SoundService.instance.play(PreviaSfx.tap);
            onSelected(avatar);
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AvatarCoaster(
                avatarId: avatar,
                size: coasterSize,
                selected: isSelected,
              ),
              const SizedBox(height: 3),
              Text(
                avatar.label.toUpperCase(),
                style: PreviaTypography.display(
                  isSelected ? p.primary : p.mutedText,
                  size: 11,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
