import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../attachments/models/attachment_model.dart';
import '../../attachments/widgets/record_attachments_sheet.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../../members/models/member_models.dart';
import '../models/energy_activity_model.dart';
import '../models/ledger_models.dart';
import '../providers/energy_provider.dart';
import '../services/activity_validators.dart';
import '../services/calculator_engine.dart';
import 'ledger_shared_widgets.dart';

class EnergyLedgerWidget extends StatefulWidget {
  const EnergyLedgerWidget({super.key});

  @override
  State<EnergyLedgerWidget> createState() => _EnergyLedgerWidgetState();
}

class _EnergyLedgerWidgetState extends State<EnergyLedgerWidget> {
  final _engine = CalculatorEngine();
  final _workspace = WorkspaceProvider();
  final _energyProvider = EnergyProvider();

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
      _energyProvider.syncWithWorkspace(_workspace);
    }
  }

  void _addLegacyGuestRow() {
    final newId = 'e_${DateTime.now().millisecondsSinceEpoch}';
    _engine.addEnergy(
      EnergyRow(
        id: newId,
        type: 'purchased-grid',
        source: 'Substation Meter #${_engine.energyRows.length + 1}',
        monthlyKwh: 15000.0,
      ),
    );
  }

  Future<void> _openFormSheet({EnergyActivity? existing}) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EnergyActivityFormSheet(
        existing: existing,
        workspace: _workspace,
        energyProvider: _energyProvider,
      ),
    );
  }

  Future<void> _confirmDelete(EnergyActivity item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Energy Record?'),
        content: Text(
          'Delete meter "${item.meterNumber}" (${item.monthlyConsumptionKwh.toStringAsFixed(0)} kWh) for ${DateFormat('MMM yyyy').format(item.reportingMonth)}?',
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
    final res = await _energyProvider.deleteEnergy(item.id);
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
      listenable: Listenable.merge([_workspace, _energyProvider, _engine]),
      builder: (context, _) {
        if (_workspace.hasActiveWorkspace) {
          return _buildSupabaseLedger();
        }
        return _buildGuestPreviewLedger();
      },
    );
  }

  Widget _buildSupabaseLedger() {
    final items = _energyProvider.items;
    final hasPeriod = _workspace.activePeriod != null;
    final canCreate = hasPeriod && _workspace.canCreate(AppModule.energy);
    final canUpdate = _workspace.canUpdate(AppModule.energy);
    final canDelete = _workspace.canDelete(AppModule.energy);
    final totalTons = _energyProvider.totalMonthlyTons;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(
          onAdd: canCreate ? () => _openFormSheet() : null,
          onRefresh: _energyProvider.isLoading ? null : _energyProvider.load,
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
          label: 'Saved Energy Records (${items.length})',
          value: '${totalTons.toStringAsFixed(3)} tCO₂e / mo',
          color: const Color(0xFF2563EB),
        ),
        const SizedBox(height: 16),

        if (_energyProvider.isLoading && items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_energyProvider.errorMessage != null && items.isEmpty)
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
                  _energyProvider.errorMessage!,
                  style: const TextStyle(
                    color: Color(0xFF991B1B),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _energyProvider.load,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Retry'),
                ),
              ],
            ),
          )
        else if (items.isEmpty)
          LedgerEmptyState(
            icon: Icons.bolt_outlined,
            message:
                'No energy meters saved for ${_workspace.activePeriod?.name ?? 'this period'}.',
            onAdd: canCreate ? () => _openFormSheet() : () {},
            buttonLabel: canCreate ? 'Add Meter' : 'No Entries Yet',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, _) => const LedgerCardDivider(),
            itemBuilder: (context, index) {
              final item = items[index];
              return _PersistedEnergyCard(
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
              label: 'Add Another Meter Entry',
              color: const Color(0xFF0F172A),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildGuestPreviewLedger() {
    final totalTons = _engine.totalEnergyTonsAnnual;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(onAdd: _addLegacyGuestRow),
        const SizedBox(height: 14),
        LedgerSummaryPill(
          label: 'Purchased Power Scope 2 Total',
          value: '${totalTons.toStringAsFixed(2)} tCO₂e / yr',
          color: const Color(0xFF2563EB),
        ),
        const SizedBox(height: 16),
        if (_engine.energyRows.isEmpty)
          LedgerEmptyState(
            icon: Icons.bolt_outlined,
            message: 'No energy meters logged.',
            onAdd: _addLegacyGuestRow,
            buttonLabel: 'Add Meter',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _engine.energyRows.length,
            separatorBuilder: (_, _) => const LedgerCardDivider(),
            itemBuilder: (context, index) {
              final row = _engine.energyRows[index];
              return _LegacyEnergyCard(
                row: row,
                index: index + 1,
                onDelete: () => _engine.removeEnergy(row.id),
                onChanged: () => _engine.refresh(),
              );
            },
          ),
          const SizedBox(height: 16),
          LedgerAddMoreButton(
            onPressed: _addLegacyGuestRow,
            label: 'Add Another Meter Entry',
            color: const Color(0xFF0F172A),
          ),
        ],
      ],
    );
  }

  Widget _buildHeader({
    VoidCallback? onAdd,
    VoidCallback? onRefresh,
  }) {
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
                  'Add Meter',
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
                    Icons.bolt_rounded,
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
                        'Electricity & Energy',
                        style: AppTypography.titleMedium.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Scope 2 · CEA Factor: 0.792 kg/kWh',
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

class _PersistedEnergyCard extends StatelessWidget {
  final EnergyActivity item;
  final int index;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _PersistedEnergyCard({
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
                'Meter #$index · ${item.scope}',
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
                color: AppColors.secondaryLight,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                monthLabel,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.secondary,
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
          '${item.meterNumber} • ${item.energySource}',
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'Monthly Consumption: ${item.monthlyConsumptionKwh.toStringAsFixed(1)} kWh',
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
              '${item.monthlyConsumptionKwh.toStringAsFixed(0)} kWh × ${item.factor}',
          result: '${item.monthlyTons.toStringAsFixed(3)} tCO₂e/mo',
          color: const Color(0xFF2563EB),
        ),
        const SizedBox(height: 8),
        RecordAttachmentsButton(
          title: '${item.meterNumber} (${DateFormat('MMM yyyy').format(item.reportingMonth)})',
          module: AppModule.energy,
          attachmentKind: AttachmentKind.energyBill,
          relatedTable: 'energy_activities',
          relatedRecordId: item.id,
          reportingPeriodId: item.reportingPeriodId,
        ),
      ],
    );
  }
}

class _EnergyActivityFormSheet extends StatefulWidget {
  final EnergyActivity? existing;
  final WorkspaceProvider workspace;
  final EnergyProvider energyProvider;

  const _EnergyActivityFormSheet({
    this.existing,
    required this.workspace,
    required this.energyProvider,
  });

  @override
  State<_EnergyActivityFormSheet> createState() =>
      _EnergyActivityFormSheetState();
}

class _EnergyActivityFormSheetState extends State<_EnergyActivityFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late String _energySource;
  late TextEditingController _meterCtrl;
  late TextEditingController _kwhCtrl;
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
    _energySource = EnergyActivity.allowedSources.contains(e?.energySource)
        ? e!.energySource
        : 'purchased-grid';
    _meterCtrl = TextEditingController(
      text: e?.meterNumber ?? 'Main Campus Substation',
    );
    _kwhCtrl = TextEditingController(
      text: '${e?.monthlyConsumptionKwh ?? 12500.0}',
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
    _meterCtrl.dispose();
    _kwhCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final input = EnergyActivityInput(
      energySource: _energySource,
      meterNumber: _meterCtrl.text.trim(),
      monthlyConsumptionKwh: double.parse(_kwhCtrl.text.trim()),
      reportingMonth: _selectedMonth,
      notes: _notesCtrl.text.trim(),
    );

    final res = widget.existing == null
        ? await widget.energyProvider.createEnergy(input)
        : await widget.energyProvider.updateEnergy(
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
                    isEdit ? 'Edit Energy Meter' : 'Add Energy Meter',
                    style: AppTypography.titleMedium,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Text(
              'Note: Diesel generators are tracked separately under Generators.',
              style: AppTypography.bodySmall.copyWith(fontSize: 11.5),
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
                  DropdownButtonFormField<String>(
                    value: _energySource,
                    style: _fieldStyle,
                    decoration: buildLedgerInputDeco('Energy Source Type'),
                    items: const [
                      DropdownMenuItem(
                        value: 'purchased-grid',
                        child: Text('Purchased Grid Power (Scope 2)'),
                      ),
                      DropdownMenuItem(
                        value: 'coal-power',
                        child: Text('Coal / Thermal Power (Scope 2)'),
                      ),
                      DropdownMenuItem(
                        value: 'natural-gas',
                        child: Text('Natural Gas / Co-Gen (Scope 1)'),
                      ),
                      DropdownMenuItem(
                        value: 'solar-power',
                        child: Text('Purchased Solar Power (0 kg/kWh)'),
                      ),
                      DropdownMenuItem(
                        value: 'wind-power',
                        child: Text('Purchased Wind Power (0 kg/kWh)'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _energySource = val);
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
                  TextFormField(
                    controller: _meterCtrl,
                    style: _fieldStyle,
                    decoration: buildLedgerInputDeco('Meter Number / Name *'),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Meter number or name is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _kwhCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: _fieldStyle,
                    decoration: buildLedgerInputDeco('Monthly Consumption (kWh)'),
                    validator: (v) =>
                        ActivityValidators.validateNonNegativeDouble(
                      v,
                      label: 'Monthly kWh',
                    ),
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
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      isEdit ? 'Update Energy Record' : 'Save Energy Record',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegacyEnergyCard extends StatefulWidget {
  final EnergyRow row;
  final int index;
  final VoidCallback onDelete;
  final VoidCallback onChanged;

  const _LegacyEnergyCard({
    required this.row,
    required this.index,
    required this.onDelete,
    required this.onChanged,
  });

  @override
  State<_LegacyEnergyCard> createState() => _LegacyEnergyCardState();
}

class _LegacyEnergyCardState extends State<_LegacyEnergyCard> {
  Future<void> _pickBill() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
    );
    if (result.isNotEmpty) {
      setState(() {
        widget.row.billAttachmentPath = result.first.path;
        widget.row.billFileName = result.first.name;
      });
      widget.onChanged();
    }
  }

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
                'Meter #${widget.index}',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF475569),
                ),
              ),
            ),
            const Spacer(),
            IconButton(
              onPressed: widget.onDelete,
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 18,
                color: Color(0xFF94A3B8),
              ),
              tooltip: 'Remove',
              constraints: const BoxConstraints(),
              padding: const EdgeInsets.all(4),
            ),
          ],
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: const [
            'purchased-grid',
            'natural-gas',
            'coal-power',
            'solar-power',
            'wind-power',
          ].contains(widget.row.type)
              ? widget.row.type
              : 'purchased-grid',
          style: _fieldStyle,
          decoration: buildLedgerInputDeco('Energy Source Type'),
          items: const [
            DropdownMenuItem(
              value: 'purchased-grid',
              child: Text('Purchased Grid Power (Scope 2)'),
            ),
            DropdownMenuItem(
              value: 'natural-gas',
              child: Text('Natural Gas / Co-Gen (Scope 1)'),
            ),
            DropdownMenuItem(
              value: 'coal-power',
              child: Text('Coal / Thermal Power (Scope 2)'),
            ),
            DropdownMenuItem(
              value: 'solar-power',
              child: Text('On-Site Solar Array (Offset / Zero)'),
            ),
            DropdownMenuItem(
              value: 'wind-power',
              child: Text('On-Site Wind Power (Offset / Zero)'),
            ),
          ],
          onChanged: (val) {
            if (val != null) {
              widget.row.type = val;
              widget.onChanged();
            }
          },
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                initialValue: widget.row.source,
                style: _fieldStyle,
                decoration: buildLedgerInputDeco('Substation / Meter Name'),
                onChanged: (val) {
                  widget.row.source = val;
                  widget.onChanged();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                initialValue: widget.row.monthlyKwh.toString(),
                keyboardType: TextInputType.number,
                style: _fieldStyle,
                decoration: buildLedgerInputDeco('Monthly kWh'),
                onChanged: (val) {
                  final parsed = double.tryParse(val) ?? 0;
                  widget.row.monthlyKwh = parsed < 0 ? 0 : parsed;
                  widget.onChanged();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        InkWell(
          onTap: _pickBill,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: widget.row.billFileName != null
                  ? const Color(0xFFF0FDF4)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: widget.row.billFileName != null
                    ? const Color(0xFF86EFAC)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  widget.row.billFileName != null
                      ? Icons.check_circle_outline_rounded
                      : Icons.receipt_long_outlined,
                  size: 16,
                  color: widget.row.billFileName != null
                      ? const Color(0xFF15803D)
                      : AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.row.billFileName ?? 'Attach Electricity Bill (PDF/IMG)',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: widget.row.billFileName != null
                          ? const Color(0xFF15803D)
                          : AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (widget.row.billFileName != null)
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        widget.row.billFileName = null;
                        widget.row.billAttachmentPath = null;
                      });
                      widget.onChanged();
                    },
                    child: const Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: Color(0xFFEF4444),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        LedgerCalcBadge(
          formula:
              '${widget.row.monthlyKwh.toStringAsFixed(0)} kWh × ${widget.row.factor} × 12',
          result: '${widget.row.annualTons.toStringAsFixed(3)} tCO₂e/yr',
          color: const Color(0xFF2563EB),
        ),
      ],
    );
  }
}
