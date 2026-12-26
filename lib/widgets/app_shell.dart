import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/sound_service.dart';
import '../theme/previa_theme.dart';
import 'ink_icons.dart';

class PreviaBackground extends StatelessWidget {
  const PreviaBackground({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxContentWidth = constraints.maxWidth >= 960
            ? 920.0
            : constraints.maxWidth;
        return Container(
          color: p.background,
          child: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: FeltDiamondPainter(
                      strokeColor: p.patternStroke,
                      isPizarra: p.isDark,
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: maxContentWidth,
                  height: constraints.maxHeight,
                  child: child,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class PreviaBottomNav extends StatelessWidget {
  const PreviaBottomNav({
    super.key,
    required this.currentTab,
    required this.onSelect,
  });

  final AppTab currentTab;
  final ValueChanged<AppTab> onSelect;

  static const _items = [
    (tab: AppTab.juegos, label: 'JUEGOS'),
    (tab: AppTab.mesa, label: 'MESA'),
    (tab: AppTab.reglas, label: 'REGLAS'),
    (tab: AppTab.perfil, label: 'PERFIL'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.navBg,
        border: Border(
          top: BorderSide(color: p.border, width: 2.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: Row(
            children: _items.map((item) {
              final active = item.tab == currentTab;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    SoundService.instance.play(PreviaSfx.tap);
                    onSelect(item.tab);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 110),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: active ? p.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: active
                          ? Border.all(color: p.border, width: 2.0)
                          : null,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        NavInkIcon(
                          tab: item.tab,
                          size: 22,
                          color: active ? p.primaryInk : p.cardText,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.label,
                          style: PreviaTypography.display(
                            active ? p.primaryInk : p.cardText,
                            size: 11.5,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PreviaTopBar extends StatelessWidget {
  const PreviaTopBar({
    super.key,
    required this.title,
    this.onBack,
    this.trailing,
  });

  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.headerBg,
        border: Border(
          bottom: BorderSide(color: p.border, width: 2.5),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              if (onBack != null) ...[
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    SoundService.instance.play(PreviaSfx.tap);
                    onBack!();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.chevron_left_rounded,
                          size: 26,
                          color: p.cardText,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: onBack == null && trailing == null
                      ? TextAlign.center
                      : TextAlign.left,
                  style: PreviaTypography.display(
                    p.cardText,
                    size: 22,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                Flexible(
                  flex: 0,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 190),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: trailing!,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
