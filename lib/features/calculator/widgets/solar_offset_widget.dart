import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../../members/models/member_models.dart';
import '../models/ledger_models.dart';
import '../models/solar_activity_model.dart';
import '../providers/solar_provider.dart';
import '../services/activity_validators.dart';
import '../services/calculator_engine.dart';
import 'ledger_shared_widgets.dart';

class SolarOffsetWidget extends StatefulWidget {
  const SolarOffsetWidget({super.key});

  @override
  State<SolarOffsetWidget> createState() => _SolarOffsetWidgetState();
}

class _SolarOffsetWidgetState extends State<SolarOffsetWidget> {
  final _engine = CalculatorEngine();
  final _workspace = WorkspaceProvider();
  final _solarProvider = SolarProvider();

  @override
  void initState() {
    super.initState();
    _workspace.addListener(_onWorkspaceChanged);
    _syncProvider();
  }

  @override
  void dispose() {
    _workspace.removeListener(_onWorkspaceChanged);
    super.dispose();
  }

  void _onWorkspaceChanged() => _syncProvider();

  void _syncProvider() {
    if (_workspace.hasActiveWorkspace) {
      _solarProvider.syncWithWorkspace(_workspace);
    }
  }

  void _addLegacyGuestRow() {
    final newId = 's_${DateTime.now().millisecondsSinceEpoch}';
    _engine.addSolar(
      SolarOffsetRow(
        id: newId,
        name: 'Rooftop Solar Array #${_engine.solarRows.length + 1}',
        capacityKw: 50.0,
        monthlyGenerationKwh: 6500.0,
      ),
    );
  }

  Future<void> _openFormSheet({SolarActivity? existing}) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SolarActivityFormSheet(
        existing: existing,
        workspace: _workspace,
        solarProvider: _solarProvider,
      ),
    );
  }

  Future<void> _confirmDelete(SolarActivity item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Solar Record?'),
        content: Text(
          'Delete "${item.arrayName}" (${item.monthlyGenerationKwh.toStringAsFixed(0)} kWh) for ${DateFormat('MMM yyyy').format(item.reportingMonth)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final res = await _solarProvider.deleteSolar(item.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message ?? 'Done'),
        backgroundColor: res.success ? AppColors.primary : AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_workspace, _solarProvider, _engine]),
      builder: (context, _) {
        if (_workspace.hasActiveWorkspace) {
          return _buildSupabaseLedger();
        }
        return _buildGuestPreviewLedger();
      },
    );
  }

  Widget _buildSupabaseLedger() {
    final items = _solarProvider.items;
    final hasPeriod = _workspace.activePeriod != null;
    final canCreate = hasPeriod && _workspace.canCreate(AppModule.solar);
    final canUpdate = _workspace.canUpdate(AppModule.solar);
    final canDelete = _workspace.canDelete(AppModule.solar);
    final totalTons = _solarProvider.totalMonthlyOffsetTons;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(
          onAdd: canCreate ? () => _openFormSheet() : null,
          onRefresh: _solarProvider.isLoading ? null : _solarProvider.load,
        ),
        const SizedBox(height: 14),
        if (!hasPeriod) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: const Text(
              'No active reporting period is selected for this institution. Create or select a reporting period first.',
              style: TextStyle(
                fontSize: 12.5,
                color: Color(0xFF92400E),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        LedgerSummaryPill(
          label: 'Saved Solar Offsets (${items.length})',
          value: '-${totalTons.toStringAsFixed(3)} tCO₂e / mo',
          color: const Color(0xFF059669),
        ),
        const SizedBox(height: 16),
        if (_solarProvider.isLoading && items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_solarProvider.errorMessage != null && items.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Column(
              children: [
                Text(
                  _solarProvider.errorMessage!,
                  style: const TextStyle(
                    color: Color(0xFF991B1B),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _solarProvider.load,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Retry'),
                ),
              ],
            ),
          )
        else if (items.isEmpty)
          LedgerEmptyState(
            icon: Icons.solar_power_outlined,
            message:
                'No solar PV arrays saved for ${_workspace.activePeriod?.name ?? 'this period'}.',
            onAdd: canCreate ? () => _openFormSheet() : () {},
            buttonLabel: canCreate ? 'Add Solar Array' : 'No Entries Yet',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, _) => const LedgerCardDivider(),
            itemBuilder: (context, index) {
              final item = items[index];
              return _PersistedSolarCard(
                item: item,
                index: index + 1,
                onEdit: canUpdate ? () => _openFormSheet(existing: item) : null,
                onDelete: canDelete ? () => _confirmDelete(item) : null,
              );
            },
          ),
          if (canCreate) ...[
            const SizedBox(height: 16),
            LedgerAddMoreButton(
              onPressed: () => _openFormSheet(),
              label: 'Add Another Solar Array',
              color: const Color(0xFF0F172A),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildGuestPreviewLedger() {
    final totalTons = _engine.totalSolarOffsetTons;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(onAdd: _addLegacyGuestRow),
        const SizedBox(height: 14),
        LedgerSummaryPill(
          label: 'Total Solar Offsets',
          value: '-${totalTons.toStringAsFixed(2)} tCO₂e / yr',
          color: const Color(0xFF059669),
        ),
        const SizedBox(height: 16),
        if (_engine.solarRows.isEmpty)
          LedgerEmptyState(
            icon: Icons.solar_power_outlined,
            message: 'No solar PV arrays logged.',
            onAdd: _addLegacyGuestRow,
            buttonLabel: 'Add Solar Array',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _engine.solarRows.length,
            separatorBuilder: (_, _) => const LedgerCardDivider(),
            itemBuilder: (context, index) {
              final row = _engine.solarRows[index];
              return _LegacySolarCard(
                row: row,
                index: index + 1,
                onDelete: () => _engine.removeSolar(row.id),
                onChanged: () => _engine.refresh(),
              );
            },
          ),
          const SizedBox(height: 16),
          LedgerAddMoreButton(
            onPressed: _addLegacyGuestRow,
            label: 'Add Another Solar Array',
            color: const Color(0xFF0F172A),
          ),
        ],
      ],
    );
  }

  Widget _buildHeader({VoidCallback? onAdd, VoidCallback? onRefresh}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 360;
        final addButton = onAdd == null
            ? const SizedBox.shrink()
            : FilledButton.icon(
                onPressed: onAdd,
                style: FilledButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  backgroundColor: const Color(0xFF0F172A),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: Text(
                  'Add Array',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.solar_power_rounded,
                    color: Color(0xFF475569),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Solar PV Clean Offsets',
                        style: AppTypography.titleMedium.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Avoided Grid Carbon · 0.792 kg/kWh',
                        style: AppTypography.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (onRefresh != null)
                  IconButton(
                    tooltip: 'Refresh records',
                    icon: const Icon(Icons.refresh_rounded, size: 20),
                    onPressed: onRefresh,
                  ),
                if (!isNarrow && onAdd != null) ...[
                  const SizedBox(width: 4),
                  addButton,
                ],
              ],
            ),
            if (isNarrow && onAdd != null) ...[
              const SizedBox(height: 8),
              addButton,
            ],
          ],
        );
      },
    );
  }
}

class _PersistedSolarCard extends StatelessWidget {
  final SolarActivity item;
  final int index;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _PersistedSolarCard({
    required this.item,
    required this.index,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final monthLabel = DateFormat('MMM yyyy').format(item.reportingMonth);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'Array #$index · ${item.categoryLabel}',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF475569),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFD1FAE5),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                monthLabel,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF065F46),
                ),
              ),
            ),
            const Spacer(),
            if (onEdit != null)
              IconButton(
                onPressed: onEdit,
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: Color(0xFF475569),
                ),
                tooltip: 'Edit',
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(4),
              ),
            if (onDelete != null)
              IconButton(
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: Color(0xFF94A3B8),
                ),
                tooltip: 'Delete',
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(4),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          item.arrayName,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          '${item.capacityKw.toStringAsFixed(1)} kW capacity · ${item.monthlyGenerationKwh.toStringAsFixed(0)} kWh generated',
          style: AppTypography.bodySmall,
        ),
        if (item.notes.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            item.notes,
            style: AppTypography.bodySmall.copyWith(
              fontStyle: FontStyle.italic,
              color: AppColors.textMuted,
            ),
          ),
        ],
        const SizedBox(height: 10),
        LedgerCalcBadge(
          formula:
              '${item.monthlyGenerationKwh.toStringAsFixed(0)} kWh × ${item.factor}',
          result: '-${item.monthlyOffsetTons.toStringAsFixed(3)} tCO₂e/mo',
          color: const Color(0xFF059669),
        ),
      ],
    );
  }
}

class _SolarActivityFormSheet extends StatefulWidget {
  final SolarActivity? existing;
  final WorkspaceProvider workspace;
  final SolarProvider solarProvider;

  const _SolarActivityFormSheet({
    this.existing,
    required this.workspace,
    required this.solarProvider,
  });

  @override
  State<_SolarActivityFormSheet> createState() =>
      _SolarActivityFormSheetState();
}

class _SolarActivityFormSheetState extends State<_SolarActivityFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _capacityCtrl;
  late TextEditingController _generationCtrl;
  late TextEditingController _notesCtrl;
  late List<DateTime> _availableMonths;
  late DateTime _selectedMonth;
  bool _isSaving = false;
  String? _errorText;

  static const _fieldStyle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.dark,
  );

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(
      text: e?.arrayName ?? 'Engineering Block Rooftop PV',
    );
    _capacityCtrl = TextEditingController(text: '${e?.capacityKw ?? 50.0}');
    _generationCtrl = TextEditingController(
      text: '${e?.monthlyGenerationKwh ?? 6200.0}',
    );
    _notesCtrl = TextEditingController(text: e?.notes ?? '');

    final period = widget.workspace.activePeriod;
    _availableMonths = period != null
        ? ActivityValidators.monthsInRange(period.startDate, period.endDate)
        : [ActivityValidators.firstDayOfMonth(DateTime.now())];

    if (e != null) {
      final target = ActivityValidators.firstDayOfMonth(e.reportingMonth);
      _selectedMonth = _availableMonths.firstWhere(
        (m) => m.year == target.year && m.month == target.month,
        orElse: () => _availableMonths.first,
      );
    } else {
      final nowMonth = ActivityValidators.firstDayOfMonth(DateTime.now());
      _selectedMonth = _availableMonths.firstWhere(
        (m) => m.year == nowMonth.year && m.month == nowMonth.month,
        orElse: () => _availableMonths.first,
      );
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _capacityCtrl.dispose();
    _generationCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final input = SolarActivityInput(
      arrayName: _nameCtrl.text.trim(),
      capacityKw: double.parse(_capacityCtrl.text.trim()),
      monthlyGenerationKwh: double.parse(_generationCtrl.text.trim()),
      reportingMonth: _selectedMonth,
      notes: _notesCtrl.text.trim(),
    );

    final res = widget.existing == null
        ? await widget.solarProvider.createSolar(input)
        : await widget.solarProvider.updateSolar(
            id: widget.existing!.id,
            input: input,
          );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (!res.success) {
      setState(() => _errorText = res.message);
      return;
    }

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message ?? 'Saved.'),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final monthFmt = DateFormat('MMMM yyyy');

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        left: 20,
        right: 20,
        top: 14,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderSubtle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    isEdit ? 'Edit Solar PV Record' : 'Add Solar PV Record',
                    style: AppTypography.titleMedium,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Text(
                  _errorText!,
                  style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _nameCtrl,
                    style: _fieldStyle,
                    decoration:
                        buildLedgerInputDeco('Solar Installation Name *'),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Solar installation name is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<DateTime>(
                    value: _selectedMonth,
                    style: _fieldStyle,
                    decoration: buildLedgerInputDeco('Reporting Month'),
                    items: _availableMonths
                        .map(
                          (m) => DropdownMenuItem<DateTime>(
                            value: m,
                            child: Text(monthFmt.format(m)),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedMonth = val);
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _capacityCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: _fieldStyle,
                          decoration: buildLedgerInputDeco('Capacity (kW) *'),
                          validator: (v) =>
                              ActivityValidators.validateNonNegativeDouble(
                            v,
                            label: 'Capacity',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _generationCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: _fieldStyle,
                          decoration:
                              buildLedgerInputDeco('Monthly Gen (kWh) *'),
                          validator: (v) =>
                              ActivityValidators.validateNonNegativeDouble(
                            v,
                            label: 'Monthly generation',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _notesCtrl,
                    style: _fieldStyle,
                    decoration: buildLedgerInputDeco('Notes (Optional)'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _isSaving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F172A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      isEdit ? 'Save Changes' : 'Save Solar Entry',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegacySolarCard extends StatelessWidget {
  final SolarOffsetRow row;
  final int index;
  final VoidCallback onDelete;
  final VoidCallback onChanged;

  const _LegacySolarCard({
    required this.row,
    required this.index,
    required this.onDelete,
    required this.onChanged,
  });

  static const _fieldStyle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.dark,
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'Array #$index',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF475569),
                ),
              ),
            ),
            const Spacer(),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 18,
                color: Color(0xFF94A3B8),
              ),
              tooltip: 'Remove',
              constraints: const BoxConstraints(),
              padding: const EdgeInsets.all(4),
              hoverColor: const Color(0xFFFEE2E2),
              highlightColor: const Color(0xFFFEE2E2),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextFormField(
          initialValue: row.name,
          style: _fieldStyle,
          decoration: buildLedgerInputDeco('Solar Installation Name'),
          onChanged: (val) {
            row.name = val;
            onChanged();
          },
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                initialValue: row.capacityKw.toString(),
                keyboardType: TextInputType.number,
                style: _fieldStyle,
                decoration: buildLedgerInputDeco('Capacity (kW)'),
                onChanged: (val) {
                  row.capacityKw = double.tryParse(val) ?? 0;
                  onChanged();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                initialValue: row.monthlyGenerationKwh.toString(),
                keyboardType: TextInputType.number,
                style: _fieldStyle,
                decoration: buildLedgerInputDeco('Monthly Gen (kWh)'),
                onChanged: (val) {
                  row.monthlyGenerationKwh = double.tryParse(val) ?? 0;
                  onChanged();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LedgerCalcBadge(
          formula:
              '${row.monthlyGenerationKwh.toStringAsFixed(0)} kWh × ${row.factor} × 12 mo',
          result: '-${row.annualOffsetTons.toStringAsFixed(3)} tCO₂e/yr',
          color: const Color(0xFF059669),
        ),
      ],
    );
  }
}
