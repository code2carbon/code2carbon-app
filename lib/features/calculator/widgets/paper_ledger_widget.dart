import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../../members/models/member_models.dart';
import '../models/ledger_models.dart';
import '../models/paper_activity_model.dart';
import '../providers/paper_provider.dart';
import '../services/activity_validators.dart';
import '../services/calculator_engine.dart';
import 'ledger_shared_widgets.dart';

class PaperLedgerWidget extends StatefulWidget {
  const PaperLedgerWidget({super.key});

  @override
  State<PaperLedgerWidget> createState() => _PaperLedgerWidgetState();
}

class _PaperLedgerWidgetState extends State<PaperLedgerWidget> {
  final _engine = CalculatorEngine();
  final _workspace = WorkspaceProvider();
  final _paperProvider = PaperProvider();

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
      _paperProvider.syncWithWorkspace(_workspace);
    }
  }

  void _addLegacyGuestDept() {
    final newId = 'p_${DateTime.now().millisecondsSinceEpoch}';
    _engine.addPaperDept(
      PaperDeptRow(
        id: newId,
        department: 'Academic Dept #${_engine.paperDeptRows.length + 1}',
        annualReams: 150.0,
      ),
    );
  }

  Future<void> _openFormSheet({PaperActivity? existing}) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PaperActivityFormSheet(
        existing: existing,
        workspace: _workspace,
        paperProvider: _paperProvider,
      ),
    );
  }

  Future<void> _confirmDelete(PaperActivity item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Paper Record?'),
        content: Text(
          'Delete "${item.departmentName}" (${item.reamCount.toStringAsFixed(0)} reams) for ${DateFormat('MMM yyyy').format(item.reportingMonth)}?',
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
    final res = await _paperProvider.deletePaper(item.id);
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
      listenable: Listenable.merge([_workspace, _paperProvider, _engine]),
      builder: (context, _) {
        if (_workspace.hasActiveWorkspace) {
          return _buildSupabaseLedger();
        }
        return _buildGuestPreviewLedger();
      },
    );
  }

  Widget _buildSupabaseLedger() {
    final items = _paperProvider.items;
    final hasPeriod = _workspace.activePeriod != null;
    final canCreate = hasPeriod && _workspace.canCreate(AppModule.paper);
    final canUpdate = _workspace.canUpdate(AppModule.paper);
    final canDelete = _workspace.canDelete(AppModule.paper);
    final deptMonthlyTons = _paperProvider.totalDepartmentMonthlyTons;
    final studentCount = _workspace.activeInstitution?.studentCount ?? 0;
    final studentKgYr = PaperActivity.studentBaselineKgAnnual(studentCount);
    final studentTonsYr = PaperActivity.studentBaselineTonsAnnual(studentCount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(
          onAdd: canCreate ? () => _openFormSheet() : null,
          onRefresh: _paperProvider.isLoading ? null : _paperProvider.load,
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
          label: 'Saved Dept Paper (${items.length})',
          value: '${deptMonthlyTons.toStringAsFixed(3)} tCO₂e / mo',
          color: const Color(0xFF4F46E5),
        ),
        const SizedBox(height: 14),
        _buildStudentBaselineCard(
          studentCount: studentCount,
          studentKgAnnual: studentKgYr,
          studentTonsAnnual: studentTonsYr,
          showNoDoubleCountHint: true,
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Department Paper Logs',
              style: GoogleFonts.inter(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Monthly: ${deptMonthlyTons.toStringAsFixed(3)} t',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                fontSize: 12,
                color: const Color(0xFF475569),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_paperProvider.isLoading && items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_paperProvider.errorMessage != null && items.isEmpty)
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
                  _paperProvider.errorMessage!,
                  style: const TextStyle(
                    color: Color(0xFF991B1B),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _paperProvider.load,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Retry'),
                ),
              ],
            ),
          )
        else if (items.isEmpty)
          LedgerEmptyState(
            icon: Icons.menu_book_outlined,
            message:
                'No paper records saved for ${_workspace.activePeriod?.name ?? 'this period'}.',
            onAdd: canCreate ? () => _openFormSheet() : () {},
            buttonLabel: canCreate ? 'Add Department' : 'No Entries Yet',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, _) => const LedgerCardDivider(),
            itemBuilder: (context, index) {
              final item = items[index];
              return _PersistedPaperCard(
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
              label: 'Add Another Department',
              color: const Color(0xFF0F172A),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildGuestPreviewLedger() {
    final deptTons = _engine.deptPaperTonsAnnual;
    final totalPaperTons = _engine.totalPaperTonsAnnual;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(onAdd: _addLegacyGuestDept),
        const SizedBox(height: 14),
        LedgerSummaryPill(
          label: 'Paper Scope 3 Total',
          value: '${totalPaperTons.toStringAsFixed(2)} tCO₂e / yr',
          color: const Color(0xFF4F46E5),
        ),
        const SizedBox(height: 14),
        _buildStudentBaselineCard(
          studentCount: _engine.profile.studentsCount,
          studentKgAnnual: _engine.studentPaperKgAnnual,
          studentTonsAnnual: _engine.studentPaperTonsAnnual,
          showNoDoubleCountHint: false,
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Department Paper Logs',
              style: GoogleFonts.inter(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Subtotal: ${deptTons.toStringAsFixed(2)} t',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                fontSize: 12,
                color: const Color(0xFF475569),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_engine.paperDeptRows.isEmpty)
          LedgerEmptyState(
            icon: Icons.menu_book_outlined,
            message: 'No departmental paper logs.',
            onAdd: _addLegacyGuestDept,
            buttonLabel: 'Add Department',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _engine.paperDeptRows.length,
            separatorBuilder: (_, _) => const LedgerCardDivider(),
            itemBuilder: (context, index) {
              final row = _engine.paperDeptRows[index];
              return _LegacyPaperDeptCard(
                row: row,
                index: index + 1,
                onDelete: () => _engine.removePaperDept(row.id),
                onChanged: () => _engine.refresh(),
              );
            },
          ),
          const SizedBox(height: 16),
          LedgerAddMoreButton(
            onPressed: _addLegacyGuestDept,
            label: 'Add Another Department',
            color: const Color(0xFF0F172A),
          ),
        ],
      ],
    );
  }

  Widget _buildStudentBaselineCard({
    required int studentCount,
    required double studentKgAnnual,
    required double studentTonsAnnual,
    required bool showNoDoubleCountHint,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.sync_rounded, size: 15, color: Color(0xFF475569)),
              const SizedBox(width: 6),
              Text(
                'Student Headcount Sync',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$studentCount Students',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF475569),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Standard benchmark: 0.75 kg paper / student / academic year.',
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Annual Paper Consumption:',
                style: AppTypography.bodySmall.copyWith(fontSize: 11.5),
              ),
              Text(
                '${studentKgAnnual.toStringAsFixed(0)} kg',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Emissions (Scope 3):',
                style: AppTypography.bodySmall.copyWith(fontSize: 11.5),
              ),
              Text(
                '${studentTonsAnnual.toStringAsFixed(3)} tCO₂e / yr',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  color: const Color(0xFF4F46E5),
                ),
              ),
            ],
          ),
          if (showNoDoubleCountHint) ...[
            const SizedBox(height: 8),
            Text(
              'Omit student exam/courseware reams from department logs below to avoid double counting.',
              style: AppTypography.bodySmall.copyWith(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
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
                  'Add Dept',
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
                    Icons.menu_book_rounded,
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
                        'Paper & Headcount Ledger',
                        style: AppTypography.titleMedium.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Scope 3 · Factor: 3.591 kg/kg',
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

class _PersistedPaperCard extends StatelessWidget {
  final PaperActivity item;
  final int index;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _PersistedPaperCard({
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
                'Dept #$index · ${item.scope}',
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
                color: const Color(0xFFE0E7FF),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                monthLabel,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF3730A3),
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
          item.departmentName,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          '${item.reamCount.toStringAsFixed(1)} reams × ${item.reamWeightKg.toStringAsFixed(1)} kg/ream = ${item.totalKg.toStringAsFixed(1)} kg',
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
          formula: '${item.totalKg.toStringAsFixed(1)} kg × ${item.factor}',
          result: '${item.monthlyTons.toStringAsFixed(3)} tCO₂e/mo',
          color: const Color(0xFF4F46E5),
        ),
      ],
    );
  }
}

class _PaperActivityFormSheet extends StatefulWidget {
  final PaperActivity? existing;
  final WorkspaceProvider workspace;
  final PaperProvider paperProvider;

  const _PaperActivityFormSheet({
    this.existing,
    required this.workspace,
    required this.paperProvider,
  });

  @override
  State<_PaperActivityFormSheet> createState() =>
      _PaperActivityFormSheetState();
}

class _PaperActivityFormSheetState extends State<_PaperActivityFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _deptCtrl;
  late TextEditingController _reamsCtrl;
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
    _deptCtrl = TextEditingController(
      text: e?.departmentName ?? 'Administrative & Registrar Office',
    );
    _reamsCtrl = TextEditingController(text: '${e?.reamCount ?? 40.0}');
    _weightCtrl = TextEditingController(text: '${e?.reamWeightKg ?? 2.5}');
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
    _deptCtrl.dispose();
    _reamsCtrl.dispose();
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

    final input = PaperActivityInput(
      departmentName: _deptCtrl.text.trim(),
      reamCount: double.parse(_reamsCtrl.text.trim()),
      reamWeightKg: double.parse(_weightCtrl.text.trim()),
      reportingMonth: _selectedMonth,
      notes: _notesCtrl.text.trim(),
    );

    final res = widget.existing == null
        ? await widget.paperProvider.createPaper(input)
        : await widget.paperProvider.updatePaper(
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
                    isEdit ? 'Edit Paper Record' : 'Add Paper Record',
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
                    controller: _deptCtrl,
                    style: _fieldStyle,
                    decoration: buildLedgerInputDeco('Department / Office Name *'),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Department name is required';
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
                          controller: _reamsCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: _fieldStyle,
                          decoration: buildLedgerInputDeco('Ream Count *'),
                          validator: (v) =>
                              ActivityValidators.validateNonNegativeDouble(
                            v,
                            label: 'Ream count',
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
                              buildLedgerInputDeco('Weight / Ream (kg) *'),
                          validator: (v) =>
                              ActivityValidators.validateNonNegativeDouble(
                            v,
                            min: 0.1,
                            label: 'Ream weight',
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
                      isEdit ? 'Save Changes' : 'Save Paper Entry',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegacyPaperDeptCard extends StatelessWidget {
  final PaperDeptRow row;
  final int index;
  final VoidCallback onDelete;
  final VoidCallback onChanged;

  const _LegacyPaperDeptCard({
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
                'Dept #$index',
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
        Row(
          children: [
            Expanded(
              child: TextFormField(
                initialValue: row.department,
                style: _fieldStyle,
                decoration: buildLedgerInputDeco('Department Name'),
                onChanged: (val) {
                  row.department = val;
                  onChanged();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                initialValue: row.annualReams.toString(),
                keyboardType: TextInputType.number,
                style: _fieldStyle,
                decoration: buildLedgerInputDeco('Reams (2.5 kg/ream)'),
                onChanged: (val) {
                  row.annualReams = double.tryParse(val) ?? 0;
                  onChanged();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LedgerCalcBadge(
          formula: '${row.totalKg.toStringAsFixed(1)} kg × 3.591 factor',
          result: '${row.annualTons.toStringAsFixed(3)} tCO₂e/yr',
          color: const Color(0xFF4F46E5),
        ),
      ],
    );
  }
}
