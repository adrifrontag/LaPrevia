import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/default_decks.dart';
import '../../models/models.dart';
import '../../services/sound_service.dart';
import '../../state/app_state.dart';
import '../../theme/previa_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/ink_icons.dart';
import '../../widgets/printed_cards.dart';
import '../../widgets/printed_dialogs.dart';
import '../../widgets/tactile_controls.dart';

enum _RulesMode { guide, editor }
enum _DeckTab { toddys, cultura, yoNunca, ruleta }

class RulesAndDecksScreen extends StatefulWidget {
  const RulesAndDecksScreen({super.key});

  @override
  State<RulesAndDecksScreen> createState() => _RulesAndDecksScreenState();
}

class _RulesAndDecksScreenState extends State<RulesAndDecksScreen> {
  _RulesMode _mode = _RulesMode.guide;
  _DeckTab _deckTab = _DeckTab.toddys;
  GameId? _expandedGame = GameId.cacho;
  TableIntensity _filterIntensity = TableIntensity.normal;
  bool _showAllIntensity = true;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);

    return Column(
      children: [
        const PreviaTopBar(title: 'REGLAS Y MAZOS'),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: TactileSegmented<_RulesMode>(
            options: const [
              (value: _RulesMode.guide, label: 'GUÍA RÁPIDA'),
              (value: _RulesMode.editor, label: 'EDITOR DE MAZOS'),
            ],
            selected: _mode,
            onSelected: (m) => setState(() => _mode = m),
          ),
        ),
        Expanded(
          child: _mode == _RulesMode.guide
              ? _buildGuideList(p)
              : _buildDeckEditor(p),
        ),
      ],
    );
  }

  Widget _buildGuideList(PreviaPalette p) {
    final state = context.read<AppState>();
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: DefaultDecksData.gameRules.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, idx) {
        final rule = DefaultDecksData.gameRules[idx];
        final isOpen = _expandedGame == rule.gameId;
        return TactileCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  SoundService.instance.play(PreviaSfx.tap);
                  setState(() {
                    _expandedGame = isOpen ? null : rule.gameId;
                  });
                },
                child: Row(
                  children: [
                    GameInkEmblem(gameId: rule.gameId, size: 38),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            rule.gameId.title,
                            style: PreviaTypography.display(p.cardText, size: 19),
                          ),
                          Text(
                            '${rule.playersLabel} · ${rule.tagline}',
                            style: PreviaTypography.body(p.mutedText, size: 12),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      isOpen
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: p.cardText,
                    ),
                  ],
                ),
              ),
              if (isOpen) ...[
                const SizedBox(height: 10),
                Container(height: 1.5, color: p.border.withValues(alpha: 0.2)),
                const SizedBox(height: 10),
                ...rule.bullets.map(
                  (b) => Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 6, right: 8),
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: p.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: p.border, width: 1),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            b,
                            style: PreviaTypography.body(p.cardText, size: 13.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                TactileButton(
                  label: 'JUGAR ${rule.gameId.title}',
                  variant: TactileVariant.primary,
                  height: 40,
                  fontSize: 15,
                  onPressed: () => state.launchGame(rule.gameId),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildDeckEditor(PreviaPalette p) {
    final state = context.watch<AppState>();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _deckTabChip(_DeckTab.toddys, 'TODDYS (1–6)', p),
                const SizedBox(width: 8),
                _deckTabChip(_DeckTab.cultura, 'CULTURA (${state.decks.culturaTopics.length})', p),
                const SizedBox(width: 8),
                _deckTabChip(_DeckTab.yoNunca, 'YO NUNCA (${state.decks.yoNuncaPrompts.length})', p),
                const SizedBox(width: 8),
                _deckTabChip(_DeckTab.ruleta, 'RULETA (${state.decks.rouletteSlices.length})', p),
              ],
            ),
          ),
        ),
        Expanded(
          child: _buildActiveDeckTab(state, p),
        ),
      ],
    );
  }

  Widget _deckTabChip(_DeckTab tab, String label, PreviaPalette p) {
    final active = _deckTab == tab;
    return GestureDetector(
      onTap: () {
        SoundService.instance.play(PreviaSfx.tap);
        setState(() => _deckTab = tab);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: active ? p.primary : p.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.border, width: 2),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: PreviaTypography.display(
            active ? p.primaryInk : p.cardText,
            size: 13.5,
          ),
        ),
      ),
    );
  }

  Widget _buildActiveDeckTab(AppState state, PreviaPalette p) {
    switch (_deckTab) {
      case _DeckTab.toddys:
        const faces = ['1', '2', '3', '4', '5', '6'];
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Toca una cara del dado (1–6) para editar su regla',
                    style: PreviaTypography.body(p.onBackground, size: 13),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () async {
                    final ok = await showPrintedConfirm(
                      context,
                      title: 'RESTAURAR REGLAS',
                      message: '¿Volver a las reglas originales de Toddys (1–6)?',
                      confirmLabel: 'RESTAURAR',
                      confirmVariant: TactileVariant.primary,
                    );
                    if (ok) await state.resetToddysRules();
                  },
                  child: Text(
                    'RESTAURAR',
                    style: PreviaTypography.display(p.primary, size: 14)
                        .copyWith(decoration: TextDecoration.underline),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...faces.map((f) {
              final text = state.decks.toddysRules[f] ?? '';
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TactileCard(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  onTap: () => _editToddysRule(f, text),
                  child: Row(
                    children: [
                      StampBadge(
                        label: f,
                        backgroundColor: f == '1' ? p.primary : p.cardAlt,
                        textColor: f == '1' ? p.primaryInk : p.cardText,
                        fontSize: 15,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          text,
                          style: PreviaTypography.body(p.cardText, size: 13.5),
                        ),
                      ),
                      Icon(Icons.edit_outlined, size: 18, color: p.mutedText),
                    ],
                  ),
                ),
              );
            }),
          ],
        );

      case _DeckTab.cultura:
        return _buildPromptDeckList(
          items: state.decks.culturaTopics,
          addLabel: '+ AGREGAR TEMA',
          onAdd: () => _addPromptDialog(isCultura: true),
          onDelete: state.removeCulturaTopic,
          p: p,
        );

      case _DeckTab.yoNunca:
        return _buildPromptDeckList(
          items: state.decks.yoNuncaPrompts,
          addLabel: '+ AGREGAR FRASE',
          onAdd: () => _addPromptDialog(isCultura: false),
          onDelete: state.removeYoNuncaPrompt,
          p: p,
        );

      case _DeckTab.ruleta:
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: TactileButton(
                    label: '+ AGREGAR GAJO',
                    variant: TactileVariant.primary,
                    height: 42,
                    fontSize: 15,
                    onPressed: _addRouletteSliceDialog,
                  ),
                ),
                const SizedBox(width: 10),
                TactileButton(
                  label: 'RESTAURAR',
                  variant: TactileVariant.secondary,
                  expand: false,
                  height: 42,
                  fontSize: 14,
                  onPressed: () async {
                    final ok = await showPrintedConfirm(
                      context,
                      title: 'RESTAURAR RULETA',
                      message: '¿Restaurar los 6 gajos originales?',
                      confirmLabel: 'RESTAURAR',
                      confirmVariant: TactileVariant.primary,
                    );
                    if (ok) await state.resetRouletteSlices();
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...state.decks.rouletteSlices.map(
              (s) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TactileCard(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      StampBadge(label: s.label, fontSize: 13),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.detail,
                          style: PreviaTypography.body(p.cardText, size: 13),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => state.removeRouletteSlice(s.id),
                        child: Icon(
                          Icons.delete_outline_rounded,
                          color: p.danger,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
    }
  }

  Widget _buildPromptDeckList({
    required List<DeckPrompt> items,
    required String addLabel,
    required VoidCallback onAdd,
    required Future<void> Function(String id) onDelete,
    required PreviaPalette p,
  }) {
    final visible = _showAllIntensity
        ? items
        : items.where((i) => i.intensity == _filterIntensity).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        TactileButton(
          label: addLabel,
          variant: TactileVariant.primary,
          height: 42,
          fontSize: 16,
          onPressed: onAdd,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _filterPill('TODOS', _showAllIntensity, () {
              setState(() => _showAllIntensity = true);
            }, p),
            ...TableIntensity.values.map((inten) {
              final active = !_showAllIntensity && _filterIntensity == inten;
              return _filterPill(inten.label, active, () {
                setState(() {
                  _showAllIntensity = false;
                  _filterIntensity = inten;
                });
              }, p);
            }),
          ],
        ),
        const SizedBox(height: 10),
        ...visible.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: TactileCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  StampBadge(
                    label: item.intensity.label,
                    backgroundColor: item.intensity == TableIntensity.spicy
                        ? p.danger
                        : p.cardAlt,
                    textColor: item.intensity == TableIntensity.spicy
                        ? p.dangerInk
                        : p.cardText,
                    fontSize: 10,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.text,
                      style: PreviaTypography.body(p.cardText, size: 13.5),
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => onDelete(item.id),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      size: 19,
                      color: p.danger,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _filterPill(
    String label,
    bool active,
    VoidCallback onTap,
    PreviaPalette p,
  ) {
    return GestureDetector(
      onTap: () {
        SoundService.instance.play(PreviaSfx.tap);
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? p.primary : p.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.border, width: 1.8),
        ),
        child: Text(
          label,
          style: PreviaTypography.display(
            active ? p.primaryInk : p.cardText,
            size: 12,
          ),
        ),
      ),
    );
  }

  Future<void> _editToddysRule(String rank, String current) async {
    final ctrl = TextEditingController(text: current);
    await showPrintedSheetDialog<void>(
      context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StarTitle(text: 'DADO $rank', fontSize: 22),
          const SizedBox(height: 12),
          TactileInput(
            label: 'DESCRIPCIÓN',
            controller: ctrl,
            maxLength: 90,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TactileButton(
                  label: 'CANCELAR',
                  variant: TactileVariant.secondary,
                  height: 42,
                  fontSize: 15,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TactileButton(
                  label: 'GUARDAR',
                  variant: TactileVariant.primary,
                  height: 42,
                  fontSize: 15,
                  onPressed: () async {
                    if (ctrl.text.trim().isNotEmpty) {
                      await context.read<AppState>().updateToddysRule(rank, ctrl.text);
                    }
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
    ctrl.dispose();
  }

  Future<void> _addPromptDialog({required bool isCultura}) async {
    final ctrl = TextEditingController();
    TableIntensity intensity = TableIntensity.normal;

    await showPrintedSheetDialog<void>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StarTitle(
              text: isCultura ? 'NUEVO TEMA' : 'NUEVA FRASE',
              fontSize: 22,
            ),
            const SizedBox(height: 12),
            TactileInput(
              label: isCultura ? 'CATEGORÍA' : 'YO NUNCA...',
              controller: ctrl,
              hintText: isCultura
                  ? 'Ej. Canciones de barra'
                  : 'Ej. he perdido el último bus',
              maxLength: 100,
            ),
            const SizedBox(height: 10),
            TactileSegmented<TableIntensity>(
              options: const [
                (value: TableIntensity.soft, label: 'SUAVE'),
                (value: TableIntensity.normal, label: 'NORMAL'),
                (value: TableIntensity.spicy, label: 'PICANTE'),
              ],
              selected: intensity,
              onSelected: (v) => setModalState(() => intensity = v),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TactileButton(
                    label: 'CANCELAR',
                    variant: TactileVariant.secondary,
                    height: 42,
                    fontSize: 15,
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TactileButton(
                    label: 'GUARDAR',
                    variant: TactileVariant.primary,
                    height: 42,
                    fontSize: 15,
                    onPressed: () async {
                      final text = ctrl.text.trim();
                      if (text.isEmpty) return;
                      final state = context.read<AppState>();
                      if (isCultura) {
                        await state.addCulturaTopic(text, intensity);
                      } else {
                        await state.addYoNuncaPrompt(text, intensity);
                      }
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
  }

  Future<void> _addRouletteSliceDialog() async {
    final labelCtrl = TextEditingController();
    final detailCtrl = TextEditingController();
    await showPrintedSheetDialog<void>(
      context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const StarTitle(text: 'NUEVO GAJO', fontSize: 22),
          const SizedBox(height: 12),
          TactileInput(
            label: 'TÍTULO CORTO',
            controller: labelCtrl,
            hintText: 'Ej. RETO',
            maxLength: 14,
          ),
          const SizedBox(height: 10),
          TactileInput(
            label: 'DESCRIPCIÓN',
            controller: detailCtrl,
            hintText: 'Ej. Cumple un reto de la mesa',
            maxLength: 60,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TactileButton(
                  label: 'CANCELAR',
                  variant: TactileVariant.secondary,
                  height: 42,
                  fontSize: 15,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TactileButton(
                  label: 'AGREGAR',
                  variant: TactileVariant.primary,
                  height: 42,
                  fontSize: 15,
                  onPressed: () async {
                    final lbl = labelCtrl.text.trim().toUpperCase();
                    if (lbl.isEmpty) return;
                    final det = detailCtrl.text.trim().isEmpty
                        ? lbl
                        : detailCtrl.text.trim();
                    await context.read<AppState>().addRouletteSlice(
                          RouletteSlice(
                            id: 'r_${DateTime.now().millisecondsSinceEpoch}',
                            label: lbl,
                            detail: det,
                            intensity: TableIntensity.normal,
                            colorKey: 'mustard',
                          ),
                        );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
    labelCtrl.dispose();
    detailCtrl.dispose();
  }
}
