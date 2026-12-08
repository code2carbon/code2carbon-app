import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../../members/models/member_models.dart';
import '../models/ledger_models.dart';
import '../models/lpg_activity_model.dart';
import '../providers/lpg_provider.dart';
import '../services/activity_validators.dart';
import '../services/calculator_engine.dart';
import 'ledger_shared_widgets.dart';

class LpgLedgerWidget extends StatefulWidget {
  const LpgLedgerWidget({super.key});

  @override
  State<LpgLedgerWidget> createState() => _LpgLedgerWidgetState();
}

class _LpgLedgerWidgetState extends State<LpgLedgerWidget> {
  final _engine = CalculatorEngine();
  final _workspace = WorkspaceProvider();
  final _lpgProvider = LpgProvider();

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
      _lpgProvider.syncWithWorkspace(_workspace);
    }
  }

  void _addLegacyGuestRow() {
    final newId = 'lpg_${DateTime.now().millisecondsSinceEpoch}';
    _engine.addLpg(
      LpgRow(
        id: newId,
        locationKey: 'canteen',
        customLocation: 'Main Cafeteria',
        cylinders: 15.0,
        weight: 19.0,
      ),
    );
  }

  Future<void> _openFormSheet({LpgActivity? existing}) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LpgActivityFormSheet(
        existing: existing,
        workspace: _workspace,
        lpgProvider: _lpgProvider,
      ),
    );
  }

  Future<void> _confirmDelete(LpgActivity item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete LPG Record?'),
        content: Text(
          'Delete "${item.displayLocation}" (${item.cylinderCount.toStringAsFixed(1)} cyl × ${item.cylinderWeightKg.toStringAsFixed(1)} kg) for ${DateFormat('MMM yyyy').format(item.reportingMonth)}?',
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
    final res = await _lpgProvider.deleteLpg(item.id);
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
      listenable: Listenable.merge([_workspace, _lpgProvider, _engine]),
      builder: (context, _) {
        if (_workspace.hasActiveWorkspace) {
          return _buildSupabaseLedger();
        }
        return _buildGuestPreviewLedger();
      },
    );
  }

  Widget _buildSupabaseLedger() {
    final items = _lpgProvider.items;
    final hasPeriod = _workspace.activePeriod != null;
    final canCreate = hasPeriod && _workspace.canCreate(AppModule.lpg);
    final canUpdate = _workspace.canUpdate(AppModule.lpg);
    final canDelete = _workspace.canDelete(AppModule.lpg);
    final totalTons = _lpgProvider.totalMonthlyTons;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(
          onAdd: canCreate ? () => _openFormSheet() : null,
          onRefresh: _lpgProvider.isLoading ? null : _lpgProvider.load,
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
          label: 'Saved LPG Records (${items.length})',
          value: '${totalTons.toStringAsFixed(3)} tCO₂e / mo',
          color: const Color(0xFFD97706),
        ),
        const SizedBox(height: 16),
        if (_lpgProvider.isLoading && items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_lpgProvider.errorMessage != null && items.isEmpty)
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
                  _lpgProvider.errorMessage!,
                  style: const TextStyle(
                    color: Color(0xFF991B1B),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _lpgProvider.load,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Retry'),
                ),
              ],
            ),
          )
        else if (items.isEmpty)
          LedgerEmptyState(
            icon: Icons.outdoor_grill_outlined,
            message:
                'No LPG kitchen records saved for ${_workspace.activePeriod?.name ?? 'this period'}.',
            onAdd: canCreate ? () => _openFormSheet() : () {},
            buttonLabel: canCreate ? 'Add LPG Entry' : 'No Entries Yet',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, _) => const LedgerCardDivider(),
            itemBuilder: (context, index) {
              final item = items[index];
              return _PersistedLpgCard(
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
              label: 'Add Another LPG Facility',
              color: const Color(0xFF0F172A),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildGuestPreviewLedger() {
    final totalTons = _engine.totalLpgTonsAnnual;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(onAdd: _addLegacyGuestRow),
        const SizedBox(height: 14),
        LedgerSummaryPill(
          label: 'LPG Kitchens Scope 1 Total',
          value: '${totalTons.toStringAsFixed(2)} tCO₂e / yr',
          color: const Color(0xFFD97706),
        ),
        const SizedBox(height: 16),
        if (_engine.lpgRows.isEmpty)
          LedgerEmptyState(
            icon: Icons.outdoor_grill_outlined,
            message: 'No LPG kitchen rows logged.',
            onAdd: _addLegacyGuestRow,
            buttonLabel: 'Add LPG Entry',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _engine.lpgRows.length,
            separatorBuilder: (_, _) => const LedgerCardDivider(),
            itemBuilder: (context, index) {
              final row = _engine.lpgRows[index];
              return _LegacyLpgCard(
                row: row,
                index: index + 1,
                onDelete: () => _engine.removeLpg(row.id),
                onChanged: () => _engine.refresh(),
              );
            },
          ),
          const SizedBox(height: 16),
          LedgerAddMoreButton(
            onPressed: _addLegacyGuestRow,
            label: 'Add Another LPG Facility',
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
                  'Add LPG',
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
                    Icons.outdoor_grill_rounded,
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
                        'LPG Dining & Mess',
                        style: AppTypography.titleMedium.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Scope 1 · Factor: 2.988 kg/kg',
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

class _PersistedLpgCard extends StatelessWidget {
  final LpgActivity item;
  final int index;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _PersistedLpgCard({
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
                'LPG Station #$index · ${item.scope}',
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
          item.displayLocation,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          '${item.cylinderCount.toStringAsFixed(1)} cylinders × ${item.cylinderWeightKg.toStringAsFixed(1)} kg = ${item.totalLpgKg.toStringAsFixed(1)} kg LPG',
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
          formula: '${item.totalLpgKg.toStringAsFixed(1)} kg × ${item.factor}',
          result: '${item.monthlyTons.toStringAsFixed(3)} tCO₂e/mo',
          color: const Color(0xFFD97706),
        ),
      ],
    );
  }
}

class _LpgActivityFormSheet extends StatefulWidget {
  final LpgActivity? existing;
  final WorkspaceProvider workspace;
  final LpgProvider lpgProvider;

  const _LpgActivityFormSheet({
    this.existing,
    required this.workspace,
    required this.lpgProvider,
  });

  @override
  State<_LpgActivityFormSheet> createState() => _LpgActivityFormSheetState();
}

class _LpgActivityFormSheetState extends State<_LpgActivityFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late String _locationKey;
  late TextEditingController _customLocationCtrl;
  late TextEditingController _cylindersCtrl;
  late TextEditingController _weightCtrl;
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
    _locationKey = LpgActivity.allowedLocations.contains(e?.locationKey)
        ? e!.locationKey
        : 'canteen';
    _customLocationCtrl = TextEditingController(text: e?.customLocation ?? '');
    _cylindersCtrl = TextEditingController(
      text: '${e?.cylinderCount ?? 15.0}',
    );
    _weightCtrl = TextEditingController(
      text: '${e?.cylinderWeightKg ?? 19.0}',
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
    _customLocationCtrl.dispose();
    _cylindersCtrl.dispose();
    _weightCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final input = LpgActivityInput(
      locationKey: _locationKey,
      customLocation:
          _locationKey == 'other' ? _customLocationCtrl.text.trim() : '',
      cylinderCount: double.parse(_cylindersCtrl.text.trim()),
      cylinderWeightKg: double.parse(_weightCtrl.text.trim()),
      reportingMonth: _selectedMonth,
      notes: _notesCtrl.text.trim(),
    );

    final res = widget.existing == null
        ? await widget.lpgProvider.createLpg(input)
        : await widget.lpgProvider.updateLpg(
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
                    isEdit ? 'Edit LPG Record' : 'Add LPG Record',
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
                  DropdownButtonFormField<String>(
                    value: _locationKey,
                    style: _fieldStyle,
                    decoration: buildLedgerInputDeco('Kitchen Location Preset'),
                    items: const [
                      DropdownMenuItem(
                        value: 'boys-hostel-mess',
                        child: Text('Boys Hostel Mess'),
                      ),
                      DropdownMenuItem(
                        value: 'girls-hostel-mess',
                        child: Text('Girls Hostel Mess'),
                      ),
                      DropdownMenuItem(
                        value: 'canteen',
                        child: Text('Campus Central Cafeteria'),
                      ),
                      DropdownMenuItem(
                        value: 'faculty-dining',
                        child: Text('Faculty Club Dining'),
                      ),
                      DropdownMenuItem(
                        value: 'other',
                        child: Text('Custom Mess / Dining Location'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _locationKey = val);
                    },
                  ),
                  if (_locationKey == 'other') ...[
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _customLocationCtrl,
                      style: _fieldStyle,
                      decoration:
                          buildLedgerInputDeco('Custom Dining Facility Name *'),
                      validator: (v) {
                        if (_locationKey == 'other' &&
                            (v == null || v.trim().isEmpty)) {
                          return 'Custom dining location name is required';
                        }
                        return null;
                      },
                    ),
                  ],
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
                          controller: _cylindersCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: _fieldStyle,
                          decoration:
                              buildLedgerInputDeco('Cylinders / Month *'),
                          validator: (v) =>
                              ActivityValidators.validateNonNegativeDouble(
                            v,
                            label: 'Cylinder count',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _weightCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: _fieldStyle,
                          decoration:
                              buildLedgerInputDeco('Weight / Cyl (kg) *'),
                          validator: (v) =>
                              ActivityValidators.validateNonNegativeDouble(
                            v,
                            min: 0.1,
                            label: 'Cylinder weight',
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
                      isEdit ? 'Save Changes' : 'Save LPG Entry',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegacyLpgCard extends StatefulWidget {
  final LpgRow row;
  final int index;
  final VoidCallback onDelete;
  final VoidCallback onChanged;

  const _LegacyLpgCard({
    required this.row,
    required this.index,
    required this.onDelete,
    required this.onChanged,
  });

  @override
  State<_LegacyLpgCard> createState() => _LegacyLpgCardState();
}

class _LegacyLpgCardState extends State<_LegacyLpgCard> {
  static const _fieldStyle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.dark,
  );

  @override
  Widget build(BuildContext context) {
    final allowedKeys = const [
      'boys-hostel-mess',
      'girls-hostel-mess',
      'canteen',
      'faculty-dining',
      'other',
    ];
    final currentKey = allowedKeys.contains(widget.row.locationKey)
        ? widget.row.locationKey
        : 'other';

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
                'LPG Station #${widget.index}',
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
              hoverColor: const Color(0xFFFEE2E2),
              highlightColor: const Color(0xFFFEE2E2),
            ),
          ],
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: currentKey,
          style: _fieldStyle,
          decoration: buildLedgerInputDeco('Kitchen Location Preset'),
          items: const [
            DropdownMenuItem(
              value: 'boys-hostel-mess',
              child: Text('Boys Hostel Mess', style: _fieldStyle),
            ),
            DropdownMenuItem(
              value: 'girls-hostel-mess',
              child: Text('Girls Hostel Mess', style: _fieldStyle),
            ),
            DropdownMenuItem(
              value: 'canteen',
              child: Text('Campus Central Cafeteria', style: _fieldStyle),
            ),
            DropdownMenuItem(
              value: 'faculty-dining',
              child: Text('Faculty Club Dining', style: _fieldStyle),
            ),
            DropdownMenuItem(
              value: 'other',
              child: Text('Custom Mess / Dining Location', style: _fieldStyle),
            ),
          ],
          onChanged: (val) {
            if (val != null) {
              setState(() {
                widget.row.locationKey = val;
              });
              widget.onChanged();
            }
          },
        ),
        const SizedBox(height: 10),
        if (currentKey == 'other') ...[
          TextFormField(
            initialValue: widget.row.customLocation,
            style: _fieldStyle,
            decoration: buildLedgerInputDeco('Custom Dining Facility Name'),
            onChanged: (val) {
              widget.row.customLocation = val;
              widget.onChanged();
            },
          ),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            Expanded(
              child: TextFormField(
                initialValue: widget.row.cylinders.toString(),
                keyboardType: TextInputType.number,
                style: _fieldStyle,
                decoration: buildLedgerInputDeco('Cylinders / Month'),
                onChanged: (val) {
                  final parsed = double.tryParse(val) ?? 0;
                  widget.row.cylinders = parsed < 0 ? 0 : parsed;
                  widget.onChanged();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                initialValue: widget.row.weight.toString(),
                keyboardType: TextInputType.number,
                style: _fieldStyle,
                decoration: buildLedgerInputDeco('Weight / Cyl (kg)'),
                onChanged: (val) {
                  final parsed = double.tryParse(val) ?? 0;
                  widget.row.weight = parsed < 0 ? 0 : parsed;
                  widget.onChanged();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LedgerCalcBadge(
          formula:
              '${widget.row.cylinders.toStringAsFixed(0)} cyl × ${widget.row.weight.toStringAsFixed(1)} kg × 2.988',
          result: '${widget.row.annualTons.toStringAsFixed(3)} tCO₂e/yr',
          color: const Color(0xFFD97706),
        ),
      ],
    );
  }
}
