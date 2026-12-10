import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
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
    await AppBottomSheet.show<void>(
      context,
      builder: (_) => _PaperActivityFormSheet(
        existing: existing,
        workspace: _workspace,
        paperProvider: _paperProvider,
      ),
    );
  }

  Future<void> _confirmDelete(PaperActivity item) async {
    final confirmed = await AppConfirmDialog.show(
      context,
      title: 'Delete Paper Record?',
      message:
          'Delete "${item.departmentName}" (${item.reamCount.toStringAsFixed(0)} reams) for ${DateFormat('MMM yyyy').format(item.reportingMonth)}?',
      confirmLabel: 'Delete',
      destructive: true,
    );

    if (!confirmed || !mounted) return;
    final res = await _paperProvider.deletePaper(item.id);
    if (!mounted) return;
    if (res.success) {
      AppSnackBar.success(context, res.message ?? 'Paper record deleted.');
    } else {
      AppSnackBar.error(context, res.message ?? 'Failed to delete record.');
    }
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
        LedgerHeader(
          icon: Icons.menu_book_rounded,
          title: 'Paper & Headcount Ledger',
          subtitle: 'Scope 3 · Factor: 3.591 kg/kg',
          accentColor: AppColors.scope3,
          accentBackground: AppColors.scope3Light,
          addLabel: 'Add Dept',
          onAdd: canCreate ? () => _openFormSheet() : null,
          onRefresh: _paperProvider.isLoading ? null : _paperProvider.load,
        ),
        const SizedBox(height: AppSpacing.md),

        if (!hasPeriod) ...[
          const LedgerNoticeBanner(
            message:
                'No active reporting period is selected for this institution. Create or select a reporting period first.',
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        LedgerSummaryPill(
          label: 'Saved Dept Paper (${items.length})',
          value: '${deptMonthlyTons.toStringAsFixed(3)} tCO₂e / mo',
          color: AppColors.scope3,
        ),
        const SizedBox(height: AppSpacing.sm),

        _buildStudentBaselineCard(
          studentCount: studentCount,
          studentKgAnnual: studentKgYr,
          studentTonsAnnual: studentTonsYr,
          showNoDoubleCountHint: true,
        ),
        const SizedBox(height: AppSpacing.md),

        _buildLogsSectionHeader(
          trailing: 'Monthly: ${deptMonthlyTons.toStringAsFixed(3)} t',
        ),
        const SizedBox(height: AppSpacing.sm),

        if (_paperProvider.isLoading && items.isEmpty)
          const AppStateView.loading(title: 'Loading paper logs...')
        else if (_paperProvider.errorMessage != null && items.isEmpty)
          LedgerNoticeBanner(
            message: _paperProvider.errorMessage!,
            isError: true,
            onRetry: _paperProvider.load,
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
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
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
            const SizedBox(height: AppSpacing.md),
            LedgerAddMoreButton(
              onPressed: () => _openFormSheet(),
              label: 'Add Another Department',
              color: AppColors.primary,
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
        LedgerHeader(
          icon: Icons.menu_book_rounded,
          title: 'Paper & Headcount Ledger',
          subtitle: 'Scope 3 · Factor: 3.591 kg/kg',
          accentColor: AppColors.scope3,
          accentBackground: AppColors.scope3Light,
          addLabel: 'Add Dept',
          onAdd: _addLegacyGuestDept,
        ),
        const SizedBox(height: AppSpacing.md),
        LedgerSummaryPill(
          label: 'Paper Scope 3 Total',
          value: '${totalPaperTons.toStringAsFixed(2)} tCO₂e / yr',
          color: AppColors.scope3,
        ),
        const SizedBox(height: AppSpacing.sm),
        _buildStudentBaselineCard(
          studentCount: _engine.profile.studentsCount,
          studentKgAnnual: _engine.studentPaperKgAnnual,
          studentTonsAnnual: _engine.studentPaperTonsAnnual,
          showNoDoubleCountHint: false,
        ),
        const SizedBox(height: AppSpacing.md),
        _buildLogsSectionHeader(
          trailing: 'Subtotal: ${deptTons.toStringAsFixed(2)} t',
        ),
        const SizedBox(height: AppSpacing.sm),
        if (_engine.paperDeptRows.isEmpty)
          LedgerEmptyState(
            icon: Icons.menu_book_outlined,
            message: 'No departmental paper logs yet.',
            onAdd: _addLegacyGuestDept,
            buttonLabel: 'Add Department',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _engine.paperDeptRows.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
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
          const SizedBox(height: AppSpacing.md),
          LedgerAddMoreButton(
            onPressed: _addLegacyGuestDept,
            label: 'Add Another Department',
            color: AppColors.primary,
          ),
        ],
      ],
    );
  }

  Widget _buildLogsSectionHeader({required String trailing}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            'Department Paper Logs',
            style: AppTypography.labelLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            trailing,
            style: AppTypography.bodySmall.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.scope3,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }

  Widget _buildStudentBaselineCard({
    required int studentCount,
    required double studentKgAnnual,
    required double studentTonsAnnual,
    required bool showNoDoubleCountHint,
  }) {
    return AppCard(
      backgroundColor: AppColors.cardBg,
      borderColor: AppColors.borderSubtle,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.sync_rounded,
                size: 16,
                color: AppColors.scope3,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Student Headcount Sync',
                  style: AppTypography.titleMedium.copyWith(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              AppBadge(
                label: '$studentCount Students',
                tone: AppBadgeTone.info,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Standard benchmark: 0.75 kg paper / student / academic year.',
            style: AppTypography.bodySmall,
          ),
          const Divider(height: AppSpacing.md + 4, color: AppColors.borderDivider),
          _BaselineMetricRow(
            label: 'Annual Paper Consumption',
            value: '${NumberFormat('#,##0').format(studentKgAnnual)} kg',
            valueColor: AppColors.textPrimary,
          ),
          const SizedBox(height: AppSpacing.xxs + 2),
          _BaselineMetricRow(
            label: 'Emissions (Scope 3)',
            value: '${studentTonsAnnual.toStringAsFixed(3)} tCO₂e / yr',
            valueColor: AppColors.scope3,
          ),
          if (showNoDoubleCountHint) ...[
            const SizedBox(height: AppSpacing.xs + 2),
            Text(
              'Omit student exam/courseware reams from department logs below to avoid double counting.',
              style: AppTypography.meta.copyWith(color: AppColors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _BaselineMetricRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _BaselineMetricRow({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypography.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          value,
          style: AppTypography.bodySmall.copyWith(
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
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
    final reamsFormatted = item.reamCount % 1 == 0
        ? item.reamCount.toStringAsFixed(0)
        : item.reamCount.toStringAsFixed(1);
    final weightFormatted = item.reamWeightKg % 1 == 0
        ? item.reamWeightKg.toStringAsFixed(0)
        : item.reamWeightKg.toStringAsFixed(1);
    final totalKgFormatted = NumberFormat('#,##0.##').format(item.totalKg);

    return LedgerRecordCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LedgerRecordHeaderRow(
            badges: [
              AppBadge(
                label: '#$index · ${item.scope}',
                tone: AppBadgeTone.info,
              ),
              AppBadge(
                label: monthLabel,
                tone: AppBadgeTone.primary,
              ),
            ],
            onEdit: onEdit,
            onDelete: onDelete,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.departmentName,
                      style: AppTypography.titleMedium.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$reamsFormatted reams × $weightFormatted kg/ream = $totalKgFormatted kg',
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    item.monthlyTons.toStringAsFixed(3),
                    style: AppTypography.displaySmall.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.scope3,
                    ),
                  ),
                  Text(
                    'tCO₂e/mo',
                    style: AppTypography.meta.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (item.notes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.notes_rounded,
                    size: 13,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: AppSpacing.xxs),
                Expanded(
                  child: Text(
                    item.notes,
                    style: AppTypography.meta.copyWith(
                      fontStyle: FontStyle.italic,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.xs + 2),
          Text(
            'Calc: $totalKgFormatted kg × ${item.factor} kg CO₂e/kg',
            style: AppTypography.meta.copyWith(color: AppColors.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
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
    AppSnackBar.success(context, res.message ?? 'Paper record saved.');
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final monthFmt = DateFormat('MMMM yyyy');

    return AppBottomSheet(
      title: isEdit ? 'Edit Paper Record' : 'Add Paper Record',
      subtitle: 'Log administrative or departmental paper reams (Scope 3)',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_errorText != null) ...[
              LedgerNoticeBanner(message: _errorText!, isError: true),
              const SizedBox(height: AppSpacing.sm),
            ],
            AppTextField(
              controller: _deptCtrl,
              label: 'Department / Office Name',
              hintText: 'e.g. Examination Cell or Registrar Office',
              requiredField: true,
              textInputAction: TextInputAction.next,
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Department name is required';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            AppDropdownField<DateTime>(
              label: 'Reporting Month',
              value: _selectedMonth,
              requiredField: true,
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
            const SizedBox(height: AppSpacing.sm),
            _PaperResponsivePair(
              first: AppTextField(
                controller: _reamsCtrl,
                label: 'Ream Count',
                hintText: 'e.g. 40',
                requiredField: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                validator: (v) => ActivityValidators.validateNonNegativeDouble(
                  v,
                  label: 'Ream count',
                ),
              ),
              second: AppTextField(
                controller: _weightCtrl,
                label: 'Weight / Ream (kg)',
                hintText: 'e.g. 2.5',
                requiredField: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                validator: (v) => ActivityValidators.validateNonNegativeDouble(
                  v,
                  min: 0.1,
                  label: 'Ream weight',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _notesCtrl,
              label: 'Notes (Optional)',
              hintText: 'Stationery requisition or printing batch note',
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (!_isSaving) _save();
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton.primary(
              label: isEdit ? 'Save Changes' : 'Save Paper Entry',
              icon: isEdit ? Icons.check_rounded : Icons.save_outlined,
              isLoading: _isSaving,
              onPressed: _save,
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

  @override
  Widget build(BuildContext context) {
    return LedgerRecordCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LedgerRecordHeaderRow(
            badges: [
              AppBadge(
                label: 'Dept #$index',
                tone: AppBadgeTone.info,
              ),
            ],
            onDelete: onDelete,
          ),
          _PaperResponsivePair(
            first: TextFormField(
              initialValue: row.department,
              style: AppTypography.inputField,
              decoration: const InputDecoration(labelText: 'Department Name'),
              onChanged: (val) {
                row.department = val;
                onChanged();
              },
            ),
            second: TextFormField(
              initialValue: row.annualReams.toString(),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: AppTypography.inputField,
              decoration:
                  const InputDecoration(labelText: 'Reams (2.5 kg/ream)'),
              onChanged: (val) {
                final parsed = double.tryParse(val) ?? 0;
                row.annualReams = parsed < 0 ? 0 : parsed;
                onChanged();
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          LedgerCalcBadge(
            formula: '${row.totalKg.toStringAsFixed(1)} kg × 3.591 factor',
            result: '${row.annualTons.toStringAsFixed(3)} tCO₂e/yr',
            color: AppColors.scope3,
          ),
        ],
      ),
    );
  }
}

class _PaperResponsivePair extends StatelessWidget {
  final Widget first;
  final Widget second;

  const _PaperResponsivePair({required this.first, required this.second});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 310) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              first,
              const SizedBox(height: AppSpacing.sm),
              second,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}
