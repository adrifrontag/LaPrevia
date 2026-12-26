import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../services/sound_service.dart';
import '../../state/app_state.dart';
import '../../theme/previa_theme.dart';
import '../../widgets/printed_cards.dart';
import '../../widgets/tactile_controls.dart';

class TableHubScreen extends StatefulWidget {
  const TableHubScreen({super.key});

  @override
  State<TableHubScreen> createState() => _TableHubScreenState();
}

class _TableHubScreenState extends State<TableHubScreen> {
  final _tableNameCtrl = TextEditingController(text: 'Sábado de previa');
  final _joinCodeCtrl = TextEditingController();
  TableIntensity _intensity = TableIntensity.normal;
  TableMode _mode = TableMode.local;
  bool _trackDrinks = true;
  bool _showJoinPanel = false;
  String? _joinError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final pending = context.read<AppState>().pendingInviteCode;
    if (pending != null && pending.isNotEmpty) {
      _joinCodeCtrl.text = pending;
      _showJoinPanel = true;
    }
  }

  @override
  void dispose() {
    _tableNameCtrl.dispose();
    _joinCodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _createTable() async {
    setState(() => _busy = true);
    await context.read<AppState>().createTable(
          name: _tableNameCtrl.text,
          intensity: _intensity,
          mode: _mode,
          trackDrinks: _trackDrinks,
        );
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _joinTable() async {
    setState(() {
      _joinError = null;
      _busy = true;
    });
    final err = await context.read<AppState>().joinTableByCode(_joinCodeCtrl.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _joinError = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = PreviaThemeScope.of(context);
    final openTables = state.openTables;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        child: Column(
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                StampBadge(
                  label: '1. ARMA TU MESA',
                  backgroundColor: p.primary,
                  textColor: p.primaryInk,
                  fontSize: 11,
                ),
                StampBadge(
                  label: '2. SUMA AMIGOS',
                  backgroundColor: p.cardAlt,
                  textColor: p.mutedText,
                  fontSize: 11,
                ),
                StampBadge(
                  label: '3. ELIGE JUEGO',
                  backgroundColor: p.cardAlt,
                  textColor: p.mutedText,
                  fontSize: 11,
                ),
              ],
            ),
            const SizedBox(height: 12),
            TactileSegmented<bool>(
              options: const [
                (value: false, label: 'CREAR MESA'),
                (value: true, label: 'UNIRME CON CÓDIGO'),
              ],
              selected: _showJoinPanel,
              onSelected: (v) => setState(() => _showJoinPanel = v),
            ),
            const SizedBox(height: 14),

            if (!_showJoinPanel)
              // Panel 1: Crear Nueva Mesa
              NotchedTicketCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: StarTitle(text: 'CREAR NUEVA MESA', fontSize: 25),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Armá tu grupo en 10 segundos y empezá a jugar.',
                      textAlign: TextAlign.center,
                      style: PreviaTypography.body(p.mutedText, size: 12.5),
                    ),
                    const SizedBox(height: 14),
                    TactileInput(
                      label: '1. NOMBRE DE LA MESA',
                      controller: _tableNameCtrl,
                      hintText: 'Sábado de previa',
                      maxLength: 32,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '2. INTENSIDAD DE PREGUNTAS',
                      style: PreviaTypography.display(p.cardText, size: 13.5),
                    ),
                    const SizedBox(height: 5),
                    TactileSegmented<TableIntensity>(
                      options: const [
                        (value: TableIntensity.soft, label: 'SUAVE'),
                        (value: TableIntensity.normal, label: 'NORMAL'),
                        (value: TableIntensity.spicy, label: 'PICANTE'),
                      ],
                      selected: _intensity,
                      onSelected: (v) => setState(() => _intensity = v),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '3. ¿CÓMO VAN A JUGAR?',
                      style: PreviaTypography.display(p.cardText, size: 13.5),
                    ),
                    const SizedBox(height: 5),
                    TactileSegmented<TableMode>(
                      options: const [
                        (value: TableMode.local, label: 'PRESENCIAL'),
                        (value: TableMode.online, label: 'EN LÍNEA'),
                      ],
                      selected: _mode,
                      activeColor: p.success,
                      activeTextColor: p.successInk,
                      onSelected: (v) => setState(() => _mode = v),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _mode == TableMode.local
                          ? 'En 1 teléfono pasando por turnos, sin internet.'
                          : 'Cada amigo entra con el código o QR en su celular.',
                      style: PreviaTypography.body(p.mutedText, size: 12.5),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Registro de tragos',
                            style: PreviaTypography.body(
                              p.cardText,
                              size: 14.5,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ),
                        TactileSwitch(
                          value: _trackDrinks,
                          onChanged: (v) => setState(() => _trackDrinks = v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TactileButton(
                      label: _busy ? 'CREANDO...' : 'CREAR MESA',
                      variant: TactileVariant.primary,
                      disabled: _busy,
                      onPressed: _createTable,
                    ),
                  ],
                ),
              )
            else
              // Panel 2: Unirse con Código
              NotchedTicketCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: StarTitle(text: 'UNIRSE CON CÓDIGO', fontSize: 24),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Pedile al anfitrión el código de 4 letras que aparece en su mesa.',
                      textAlign: TextAlign.center,
                      style: PreviaTypography.body(p.mutedText, size: 12.5),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'CÓDIGO DE ACCESO',
                      style: PreviaTypography.display(p.cardText, size: 13.5),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: p.inputBg,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(
                                color: _joinError != null ? p.danger : p.border,
                                width: 2.2,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: TextField(
                              controller: _joinCodeCtrl,
                              maxLength: 4,
                              textAlign: TextAlign.center,
                              textCapitalization: TextCapitalization.characters,
                              onChanged: (val) {
                                final upper = val.toUpperCase();
                                if (upper != val) {
                                  _joinCodeCtrl.value = TextEditingValue(
                                    text: upper,
                                    selection: TextSelection.collapsed(offset: upper.length),
                                  );
                                }
                              },
                              onSubmitted: (_) => _joinTable(),
                              style: PreviaTypography.mono(
                                p.cardText,
                                size: 22,
                                letterSpacing: 3.2,
                              ),
                              decoration: InputDecoration(
                                counterText: '',
                                hintText: 'K7M2',
                                hintStyle: PreviaTypography.mono(
                                  p.mutedText.withValues(alpha: 0.5),
                                  size: 22,
                                  letterSpacing: 3.2,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 118,
                          child: TactileButton(
                            label: 'ENTRAR',
                            variant: TactileVariant.success,
                            height: 48,
                            disabled: _busy,
                            onPressed: _joinTable,
                          ),
                        ),
                      ],
                    ),
                    if (_joinError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _joinError!,
                        style: PreviaTypography.body(
                          p.danger,
                          size: 13,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

            if (openTables.isNotEmpty) ...[
              const SizedBox(height: 16),
              TactileCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MESAS ABIERTAS RECIENTES',
                      style: PreviaTypography.display(p.cardText, size: 16),
                    ),
                    const SizedBox(height: 8),
                    ...openTables.take(4).map(
                      (t) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: GestureDetector(
                          onTap: () {
                            SoundService.instance.play(PreviaSfx.tap);
                            state.joinTableByCode(t.code);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: p.cardAlt,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: p.border, width: 1.8),
                            ),
                            child: Row(
                              children: [
                                StampBadge(
                                  label: t.code,
                                  mono: true,
                                  fontSize: 13,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    t.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: PreviaTypography.body(
                                      p.cardText,
                                      size: 14,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${t.players.length} jug.',
                                  style: PreviaTypography.body(p.mutedText, size: 12.5),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
