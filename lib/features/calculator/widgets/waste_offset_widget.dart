import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/constants/emission_factors.dart';
import '../../../shared/widgets/design_system.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../../members/models/member_models.dart';
import '../models/ledger_models.dart';
import '../models/waste_activity_model.dart';
import '../providers/waste_provider.dart';
import '../services/activity_validators.dart';
import '../services/calculator_engine.dart';
import 'ledger_shared_widgets.dart';

class WasteOffsetWidget extends StatefulWidget {
  const WasteOffsetWidget({super.key});

  @override
  State<WasteOffsetWidget> createState() => _WasteOffsetWidgetState();
}

class _WasteOffsetWidgetState extends State<WasteOffsetWidget> {
  final _engine = CalculatorEngine();
  final _workspace = WorkspaceProvider();
  final _wasteProvider = WasteProvider();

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
      _wasteProvider.syncWithWorkspace(_workspace);
    }
  }

  void _addLegacyGuestRow() {
    final newId = 'w_${DateTime.now().millisecondsSinceEpoch}';
    _engine.addWaste(
      WasteOffsetRow(
        id: newId,
        materialKey: 'organic',
        monthlyRecycledKg: 400.0,
      ),
    );
  }

  Future<void> _openFormSheet({WasteActivity? existing}) async {
    await AppBottomSheet.show<void>(
      context,
      builder: (_) => _WasteActivityFormSheet(
        existing: existing,
        workspace: _workspace,
        wasteProvider: _wasteProvider,
      ),
    );
  }

  Future<void> _confirmDelete(WasteActivity item) async {
    final confirmed = await AppConfirmDialog.show(
      context,
      title: 'Delete Waste Stream?',
      message:
          'Delete "${item.displayMaterial}" (${item.monthlyRecycledKg.toStringAsFixed(0)} kg) for ${DateFormat('MMM yyyy').format(item.reportingMonth)}?',
      confirmLabel: 'Delete',
      destructive: true,
    );

    if (!confirmed || !mounted) return;
    final res = await _wasteProvider.deleteWaste(item.id);
    if (!mounted) return;
    if (res.success) {
      AppSnackBar.success(context, res.message ?? 'Waste stream deleted.');
    } else {
      AppSnackBar.error(context, res.message ?? 'Failed to delete record.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_workspace, _wasteProvider, _engine]),
      builder: (context, _) {
        if (_workspace.hasActiveWorkspace) {
          return _buildSupabaseLedger();
        }
        return _buildGuestPreviewLedger();
      },
    );
  }

  Widget _buildSupabaseLedger() {
    final items = _wasteProvider.items;
    final hasPeriod = _workspace.activePeriod != null;
    final canCreate = hasPeriod && _workspace.canCreate(AppModule.waste);
    final canUpdate = _workspace.canUpdate(AppModule.waste);
    final canDelete = _workspace.canDelete(AppModule.waste);
    final totalTons = _wasteProvider.totalMonthlyOffsetTons;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LedgerHeader(
          icon: Icons.recycling_rounded,
          title: 'Waste Recycling & Offsets',
          subtitle:
              'Avoided Landfill Emissions (${WasteActivity.allowedMaterials.length} materials)',
          accentColor: AppColors.offset,
          accentBackground: AppColors.offsetLight,
          addLabel: 'Add Stream',
          onAdd: canCreate ? () => _openFormSheet() : null,
          onRefresh: _wasteProvider.isLoading ? null : _wasteProvider.load,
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
          label: 'Saved Waste Offsets (${items.length})',
          value: '-${totalTons.toStringAsFixed(3)} tCO₂e / mo',
          color: AppColors.offset,
        ),
        const SizedBox(height: AppSpacing.md),

        if (_wasteProvider.isLoading && items.isEmpty)
          const AppStateView.loading(title: 'Loading waste recycling records...')
        else if (_wasteProvider.errorMessage != null && items.isEmpty)
          LedgerNoticeBanner(
            message: _wasteProvider.errorMessage!,
            isError: true,
            onRetry: _wasteProvider.load,
          )
        else if (items.isEmpty)
          LedgerEmptyState(
            icon: Icons.recycling_outlined,
            message:
                'No waste recycling records saved for ${_workspace.activePeriod?.name ?? 'this period'}.',
            onAdd: canCreate ? () => _openFormSheet() : () {},
            buttonLabel:
                canCreate ? 'Add Recycled Material' : 'No Entries Yet',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final item = items[index];
              return _PersistedWasteCard(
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
              label: 'Add Another Waste Stream',
              color: AppColors.primary,
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildGuestPreviewLedger() {
    final totalTons = _engine.totalWasteOffsetTons;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LedgerHeader(
          icon: Icons.recycling_rounded,
          title: 'Waste Recycling & Offsets',
          subtitle:
              'Avoided Landfill Emissions (${WasteActivity.allowedMaterials.length} materials)',
          accentColor: AppColors.offset,
          accentBackground: AppColors.offsetLight,
          addLabel: 'Add Stream',
          onAdd: _addLegacyGuestRow,
        ),
        const SizedBox(height: AppSpacing.md),
        LedgerSummaryPill(
          label: 'Total Waste Recycling Offsets',
          value: '-${totalTons.toStringAsFixed(2)} tCO₂e / yr',
          color: AppColors.offset,
        ),
        const SizedBox(height: AppSpacing.md),
        if (_engine.wasteRows.isEmpty)
          LedgerEmptyState(
            icon: Icons.recycling_outlined,
            message: 'No waste recycling logged yet.',
            onAdd: _addLegacyGuestRow,
            buttonLabel: 'Add Recycled Material',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _engine.wasteRows.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final row = _engine.wasteRows[index];
              return _LegacyWasteCard(
                row: row,
                index: index + 1,
                onDelete: () => _engine.removeWaste(row.id),
                onChanged: () => _engine.refresh(),
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          LedgerAddMoreButton(
            onPressed: _addLegacyGuestRow,
            label: 'Add Another Waste Stream',
            color: AppColors.primary,
          ),
        ],
      ],
    );
  }
}

class _PersistedWasteCard extends StatelessWidget {
  final WasteActivity item;
  final int index;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _PersistedWasteCard({
    required this.item,
    required this.index,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final monthLabel = DateFormat('MMM yyyy').format(item.reportingMonth);
    final kgFormatted = NumberFormat('#,##0.##').format(item.monthlyRecycledKg);

    return LedgerRecordCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LedgerRecordHeaderRow(
            badges: [
              AppBadge(
                label: '#$index · ${item.categoryLabel}',
                tone: AppBadgeTone.success,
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
                      item.displayMaterial,
                      style: AppTypography.titleMedium.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Monthly Recycled: $kgFormatted kg',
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
                    '-${item.monthlyOffsetTons.toStringAsFixed(3)}',
                    style: AppTypography.displaySmall.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.offset,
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
            'Calc: $kgFormatted kg × ${item.factor.toStringAsFixed(2)} kg CO₂e/kg avoided',
            style: AppTypography.meta.copyWith(color: AppColors.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _WasteActivityFormSheet extends StatefulWidget {
  final WasteActivity? existing;
  final WorkspaceProvider workspace;
  final WasteProvider wasteProvider;

  const _WasteActivityFormSheet({
    this.existing,
    required this.workspace,
    required this.wasteProvider,
  });

  @override
  State<_WasteActivityFormSheet> createState() =>
      _WasteActivityFormSheetState();
}

class _WasteActivityFormSheetState extends State<_WasteActivityFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late String _materialKey;
  late TextEditingController _recycledKgCtrl;
  late TextEditingController _notesCtrl;
  late List<DateTime> _availableMonths;
  late DateTime _selectedMonth;
  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _materialKey = WasteActivity.allowedMaterials.contains(e?.materialKey)
        ? e!.materialKey
        : 'organic';
    _recycledKgCtrl = TextEditingController(
      text: '${e?.monthlyRecycledKg ?? 400.0}',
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
    _recycledKgCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final input = WasteActivityInput(
      materialKey: _materialKey,
      monthlyRecycledKg: double.parse(_recycledKgCtrl.text.trim()),
      reportingMonth: _selectedMonth,
      notes: _notesCtrl.text.trim(),
    );

    final res = widget.existing == null
        ? await widget.wasteProvider.createWaste(input)
        : await widget.wasteProvider.updateWaste(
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
    AppSnackBar.success(context, res.message ?? 'Waste stream saved.');
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final monthFmt = DateFormat('MMMM yyyy');
    final materials = WasteActivity.allowedMaterials;

    return AppBottomSheet(
      title: isEdit ? 'Edit Waste Stream' : 'Add Waste Stream',
      subtitle: 'Log recycled or composted material for avoided landfill emissions',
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
            AppDropdownField<String>(
              label: 'Material Category',
              value: _materialKey,
              requiredField: true,
              items: materials.map((key) {
                final factor = EmissionFactors.wasteCoefficients[key]!;
                final title = WasteActivity.labelForMaterial(key);
                return DropdownMenuItem(
                  value: key,
                  child: Text('$title ($factor kg avoided/kg)'),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _materialKey = val);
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
            AppTextField(
              controller: _recycledKgCtrl,
              label: 'Monthly Recycled / Composted (kg)',
              hintText: 'e.g. 400',
              requiredField: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.next,
              validator: (v) => ActivityValidators.validateNonNegativeDouble(
                v,
                label: 'Recycled mass',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _notesCtrl,
              label: 'Notes (Optional)',
              hintText: 'Recycler vendor, compost pit, or manifest ID',
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (!_isSaving) _save();
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton.primary(
              label: isEdit ? 'Save Changes' : 'Save Waste Stream',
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

class _LegacyWasteCard extends StatelessWidget {
  final WasteOffsetRow row;
  final int index;
  final VoidCallback onDelete;
  final VoidCallback onChanged;

  const _LegacyWasteCard({
    required this.row,
    required this.index,
    required this.onDelete,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final materials = EmissionFactors.wasteCoefficients.keys.toList();

    return LedgerRecordCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LedgerRecordHeaderRow(
            badges: [
              AppBadge(
                label: 'Stream #$index · Circular Offset',
                tone: AppBadgeTone.success,
              ),
            ],
            onDelete: onDelete,
          ),
          AppDropdownField<String>(
            label: 'Material Category',
            value: materials.contains(row.materialKey)
                ? row.materialKey
                : materials.first,
            items: materials.map((key) {
              final factor = EmissionFactors.wasteCoefficients[key]!;
              final title = WasteActivity.labelForMaterial(key);
              return DropdownMenuItem(
                value: key,
                child: Text('$title ($factor kg avoided/kg)'),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) {
                row.materialKey = val;
                onChanged();
              }
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          TextFormField(
            initialValue: row.monthlyRecycledKg.toString(),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: AppTypography.inputField,
            decoration: const InputDecoration(
              labelText: 'Monthly Recycled / Composted (kg)',
            ),
            onChanged: (val) {
              final parsed = double.tryParse(val) ?? 0;
              row.monthlyRecycledKg = parsed < 0 ? 0 : parsed;
              onChanged();
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          LedgerCalcBadge(
            formula: 'Factor: ${row.factor.toStringAsFixed(2)} kg/kg',
            result: 'Avoided: -${row.annualOffsetTons.toStringAsFixed(3)} t',
            color: AppColors.offset,
          ),
        ],
      ),
    );
  }
}
