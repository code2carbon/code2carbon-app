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
import '../models/generator_activity_model.dart';
import '../models/ledger_models.dart';
import '../providers/generator_provider.dart';
import '../services/activity_validators.dart';
import '../services/calculator_engine.dart';
import 'ledger_shared_widgets.dart';

class GeneratorLedgerWidget extends StatefulWidget {
  const GeneratorLedgerWidget({super.key});

  @override
  State<GeneratorLedgerWidget> createState() => _GeneratorLedgerWidgetState();
}

class _GeneratorLedgerWidgetState extends State<GeneratorLedgerWidget> {
  final _engine = CalculatorEngine();
  final _workspace = WorkspaceProvider();
  final _generatorProvider = GeneratorProvider();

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
      _generatorProvider.syncWithWorkspace(_workspace);
    }
  }

  void _addLegacyGuestRow() {
    final newId = 'g_${DateTime.now().millisecondsSinceEpoch}';
    _engine.addGenerator(
      GeneratorRow(
        id: newId,
        location: 'Backup Generator #${_engine.generators.length + 1}',
        monthlyDieselLitres: 400.0,
      ),
    );
  }

  Future<void> _openFormSheet({GeneratorActivity? existing}) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GeneratorActivityFormSheet(
        existing: existing,
        workspace: _workspace,
        generatorProvider: _generatorProvider,
      ),
    );
  }

  Future<void> _confirmDelete(GeneratorActivity item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Generator Record?'),
        content: Text(
          'Delete "${item.generatorType}" (${item.monthlyFuelConsumptionLitres.toStringAsFixed(0)} L) for ${DateFormat('MMM yyyy').format(item.reportingMonth)}?',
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
    final res = await _generatorProvider.deleteGenerator(item.id);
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
      listenable: Listenable.merge([_workspace, _generatorProvider, _engine]),
      builder: (context, _) {
        if (_workspace.hasActiveWorkspace) {
          return _buildSupabaseLedger();
        }
        return _buildGuestPreviewLedger();
      },
    );
  }

  Widget _buildSupabaseLedger() {
    final items = _generatorProvider.items;
    final hasPeriod = _workspace.activePeriod != null;
    final canCreate = hasPeriod && _workspace.canCreate(AppModule.generators);
    final canUpdate = _workspace.canUpdate(AppModule.generators);
    final canDelete = _workspace.canDelete(AppModule.generators);
    final totalTons = _generatorProvider.totalMonthlyTons;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(
          onAdd: canCreate ? () => _openFormSheet() : null,
          onRefresh:
              _generatorProvider.isLoading ? null : _generatorProvider.load,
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
          label: 'Saved Generator Records (${items.length})',
          value: '${totalTons.toStringAsFixed(3)} tCO₂e / mo',
          color: const Color(0xFFD97706),
        ),
        const SizedBox(height: 16),
        if (_generatorProvider.isLoading && items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_generatorProvider.errorMessage != null && items.isEmpty)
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
                  _generatorProvider.errorMessage!,
                  style: const TextStyle(
                    color: Color(0xFF991B1B),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _generatorProvider.load,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Retry'),
                ),
              ],
            ),
          )
        else if (items.isEmpty)
          LedgerEmptyState(
            icon: Icons.electrical_services_outlined,
            message:
                'No generator records saved for ${_workspace.activePeriod?.name ?? 'this period'}.',
            onAdd: canCreate ? () => _openFormSheet() : () {},
            buttonLabel: canCreate ? 'Add GenSet' : 'No Entries Yet',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, _) => const LedgerCardDivider(),
            itemBuilder: (context, index) {
              final item = items[index];
              return _PersistedGeneratorCard(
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
              label: 'Add Another Generator',
              color: const Color(0xFF0F172A),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildGuestPreviewLedger() {
    final totalTons = _engine.totalGeneratorTonsAnnual;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(onAdd: _addLegacyGuestRow),
        const SizedBox(height: 14),
        LedgerSummaryPill(
          label: 'Generator Scope 1 Total',
          value: '${totalTons.toStringAsFixed(2)} tCO₂e / yr',
          color: const Color(0xFFD97706),
        ),
        const SizedBox(height: 16),
        if (_engine.generators.isEmpty)
          LedgerEmptyState(
            icon: Icons.electrical_services_outlined,
            message: 'No generators logged.',
            onAdd: _addLegacyGuestRow,
            buttonLabel: 'Add GenSet',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _engine.generators.length,
            separatorBuilder: (_, _) => const LedgerCardDivider(),
            itemBuilder: (context, index) {
              final row = _engine.generators[index];
              return _LegacyGeneratorCard(
                row: row,
                index: index + 1,
                onDelete: () => _engine.removeGenerator(row.id),
                onChanged: () => _engine.refresh(),
              );
            },
          ),
          const SizedBox(height: 16),
          LedgerAddMoreButton(
            onPressed: _addLegacyGuestRow,
            label: 'Add Another Generator',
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
                  'Add GenSet',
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
                    Icons.electrical_services_rounded,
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
                        'Diesel Generators',
                        style: AppTypography.titleMedium.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Scope 1 · Direct Fuel Factor: 2.684 kg/L',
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

class _PersistedGeneratorCard extends StatelessWidget {
  final GeneratorActivity item;
  final int index;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _PersistedGeneratorCard({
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
                'Generator #$index · ${item.scope}',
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
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                monthLabel,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFFB45309),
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
          '${item.generatorType} (${item.fuelType.toUpperCase()})',
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'Monthly Fuel: ${item.monthlyFuelConsumptionLitres.toStringAsFixed(1)} Litres',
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
              '${item.monthlyFuelConsumptionLitres.toStringAsFixed(0)} L × ${item.factor}',
          result: '${item.monthlyTons.toStringAsFixed(3)} tCO₂e/mo',
          color: const Color(0xFFD97706),
        ),
        const SizedBox(height: 8),
        RecordAttachmentsButton(
          title: '${item.generatorType} (${DateFormat('MMM yyyy').format(item.reportingMonth)})',
          module: AppModule.generators,
          attachmentKind: AttachmentKind.generatorBill,
          relatedTable: 'generator_activities',
          relatedRecordId: item.id,
          reportingPeriodId: item.reportingPeriodId,
        ),
      ],
    );
  }
}

class _GeneratorActivityFormSheet extends StatefulWidget {
  final GeneratorActivity? existing;
  final WorkspaceProvider workspace;
  final GeneratorProvider generatorProvider;

  const _GeneratorActivityFormSheet({
    this.existing,
    required this.workspace,
    required this.generatorProvider,
  });

  @override
  State<_GeneratorActivityFormSheet> createState() =>
      _GeneratorActivityFormSheetState();
}

class _GeneratorActivityFormSheetState
    extends State<_GeneratorActivityFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late String _fuelType;
  late TextEditingController _nameCtrl;
  late TextEditingController _litresCtrl;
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
    _fuelType = GeneratorActivity.allowedFuels.contains(e?.fuelType)
        ? e!.fuelType
        : 'diesel';
    _nameCtrl = TextEditingController(
      text: e?.generatorType ?? 'Central Campus Substation DG',
    );
    _litresCtrl = TextEditingController(
      text: '${e?.monthlyFuelConsumptionLitres ?? 450.0}',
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
    _litresCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final input = GeneratorActivityInput(
      generatorType: _nameCtrl.text.trim(),
      fuelType: _fuelType,
      monthlyFuelConsumptionLitres: double.parse(_litresCtrl.text.trim()),
      reportingMonth: _selectedMonth,
      notes: _notesCtrl.text.trim(),
    );

    final res = widget.existing == null
        ? await widget.generatorProvider.createGenerator(input)
        : await widget.generatorProvider.updateGenerator(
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
                    isEdit ? 'Edit Generator Record' : 'Add Generator Record',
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
                        buildLedgerInputDeco('Generator Location / Name *'),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Generator location or name is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _fuelType,
                    style: _fieldStyle,
                    decoration: buildLedgerInputDeco('Fuel Type'),
                    items: const [
                      DropdownMenuItem(value: 'diesel', child: Text('Diesel')),
                      DropdownMenuItem(value: 'petrol', child: Text('Petrol')),
                      DropdownMenuItem(
                        value: 'natural-gas',
                        child: Text('Natural Gas'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _fuelType = val);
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
                    controller: _litresCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: _fieldStyle,
                    decoration:
                        buildLedgerInputDeco('Monthly Fuel (Litres) *'),
                    validator: (v) =>
                        ActivityValidators.validateNonNegativeDouble(
                      v,
                      label: 'Fuel consumption',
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
                      isEdit
                          ? 'Update Generator Record'
                          : 'Save Generator Record',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegacyGeneratorCard extends StatefulWidget {
  final GeneratorRow row;
  final int index;
  final VoidCallback onDelete;
  final VoidCallback onChanged;

  const _LegacyGeneratorCard({
    required this.row,
    required this.index,
    required this.onDelete,
    required this.onChanged,
  });

  @override
  State<_LegacyGeneratorCard> createState() => _LegacyGeneratorCardState();
}

class _LegacyGeneratorCardState extends State<_LegacyGeneratorCard> {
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
                'Generator #${widget.index}',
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
        Row(
          children: [
            Expanded(
              child: TextFormField(
                initialValue: widget.row.location,
                style: _fieldStyle,
                decoration: buildLedgerInputDeco('Location / Name'),
                onChanged: (val) {
                  widget.row.location = val;
                  widget.onChanged();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                initialValue: widget.row.monthlyDieselLitres.toString(),
                keyboardType: TextInputType.number,
                style: _fieldStyle,
                decoration: buildLedgerInputDeco('Diesel (L/mo)'),
                onChanged: (val) {
                  final parsed = double.tryParse(val) ?? 0;
                  widget.row.monthlyDieselLitres = parsed < 0 ? 0 : parsed;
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
                    widget.row.billFileName ??
                        'Attach Diesel Slip / Bill (PDF/IMG)',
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
              '${widget.row.monthlyDieselLitres.toStringAsFixed(0)} L × 2.684 × 12 mo',
          result: '${widget.row.annualTons.toStringAsFixed(3)} tCO₂e/yr',
          color: const Color(0xFFD97706),
        ),
      ],
    );
  }
}
