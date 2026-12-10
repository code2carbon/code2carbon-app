import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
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
    await AppBottomSheet.show<void>(
      context,
      builder: (_) => _SolarActivityFormSheet(
        existing: existing,
        workspace: _workspace,
        solarProvider: _solarProvider,
      ),
    );
  }

  Future<void> _confirmDelete(SolarActivity item) async {
    final confirmed = await AppConfirmDialog.show(
      context,
      title: 'Delete Solar Record?',
      message:
          'Delete "${item.arrayName}" (${item.monthlyGenerationKwh.toStringAsFixed(0)} kWh) for ${DateFormat('MMM yyyy').format(item.reportingMonth)}?',
      confirmLabel: 'Delete',
      destructive: true,
    );

    if (!confirmed || !mounted) return;
    final res = await _solarProvider.deleteSolar(item.id);
    if (!mounted) return;
    if (res.success) {
      AppSnackBar.success(context, res.message ?? 'Solar record deleted.');
    } else {
      AppSnackBar.error(context, res.message ?? 'Failed to delete record.');
    }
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
        LedgerHeader(
          icon: Icons.solar_power_rounded,
          title: 'Solar PV Clean Offsets',
          subtitle: 'Avoided Grid Carbon · 0.792 kg/kWh',
          accentColor: AppColors.offset,
          accentBackground: AppColors.offsetLight,
          addLabel: 'Add Array',
          onAdd: canCreate ? () => _openFormSheet() : null,
          onRefresh: _solarProvider.isLoading ? null : _solarProvider.load,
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
          label: 'Saved Solar Offsets (${items.length})',
          value: '-${totalTons.toStringAsFixed(3)} tCO₂e / mo',
          color: AppColors.offset,
        ),
        const SizedBox(height: AppSpacing.md),

        if (_solarProvider.isLoading && items.isEmpty)
          const AppStateView.loading(title: 'Loading solar PV records...')
        else if (_solarProvider.errorMessage != null && items.isEmpty)
          LedgerNoticeBanner(
            message: _solarProvider.errorMessage!,
            isError: true,
            onRetry: _solarProvider.load,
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
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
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
            const SizedBox(height: AppSpacing.md),
            LedgerAddMoreButton(
              onPressed: () => _openFormSheet(),
              label: 'Add Another Solar Array',
              color: AppColors.primary,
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
        LedgerHeader(
          icon: Icons.solar_power_rounded,
          title: 'Solar PV Clean Offsets',
          subtitle: 'Avoided Grid Carbon · 0.792 kg/kWh',
          accentColor: AppColors.offset,
          accentBackground: AppColors.offsetLight,
          addLabel: 'Add Array',
          onAdd: _addLegacyGuestRow,
        ),
        const SizedBox(height: AppSpacing.md),
        LedgerSummaryPill(
          label: 'Total Solar Offsets',
          value: '-${totalTons.toStringAsFixed(2)} tCO₂e / yr',
          color: AppColors.offset,
        ),
        const SizedBox(height: AppSpacing.md),
        if (_engine.solarRows.isEmpty)
          LedgerEmptyState(
            icon: Icons.solar_power_outlined,
            message: 'No solar PV arrays logged yet.',
            onAdd: _addLegacyGuestRow,
            buttonLabel: 'Add Solar Array',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _engine.solarRows.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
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
          const SizedBox(height: AppSpacing.md),
          LedgerAddMoreButton(
            onPressed: _addLegacyGuestRow,
            label: 'Add Another Solar Array',
            color: AppColors.primary,
          ),
        ],
      ],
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
    final kwhFormatted =
        NumberFormat('#,##0.##').format(item.monthlyGenerationKwh);
    final kwFormatted = item.capacityKw % 1 == 0
        ? item.capacityKw.toStringAsFixed(0)
        : item.capacityKw.toStringAsFixed(1);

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
                      item.arrayName,
                      style: AppTypography.titleMedium.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$kwFormatted kW capacity · $kwhFormatted kWh generated',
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
            'Calc: $kwhFormatted kWh × ${item.factor} kg CO₂e/kWh avoided',
            style: AppTypography.meta.copyWith(color: AppColors.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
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
    AppSnackBar.success(context, res.message ?? 'Solar PV record saved.');
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final monthFmt = DateFormat('MMMM yyyy');

    return AppBottomSheet(
      title: isEdit ? 'Edit Solar PV Record' : 'Add Solar PV Record',
      subtitle: 'Log rooftop solar generation for avoided grid carbon offset',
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
              controller: _nameCtrl,
              label: 'Solar Installation Name',
              hintText: 'e.g. Engineering Block Rooftop PV',
              requiredField: true,
              textInputAction: TextInputAction.next,
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Solar installation name is required';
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
            _SolarResponsivePair(
              first: AppTextField(
                controller: _capacityCtrl,
                label: 'Capacity (kW)',
                hintText: 'e.g. 50',
                requiredField: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                validator: (v) => ActivityValidators.validateNonNegativeDouble(
                  v,
                  label: 'Capacity',
                ),
              ),
              second: AppTextField(
                controller: _generationCtrl,
                label: 'Monthly Gen (kWh)',
                hintText: 'e.g. 6200',
                requiredField: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                validator: (v) => ActivityValidators.validateNonNegativeDouble(
                  v,
                  label: 'Monthly generation',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _notesCtrl,
              label: 'Notes (Optional)',
              hintText: 'Net-metering meter ID or inverter log',
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (!_isSaving) _save();
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton.primary(
              label: isEdit ? 'Save Changes' : 'Save Solar Entry',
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

  @override
  Widget build(BuildContext context) {
    return LedgerRecordCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LedgerRecordHeaderRow(
            badges: [
              AppBadge(
                label: 'Array #$index',
                tone: AppBadgeTone.success,
              ),
            ],
            onDelete: onDelete,
          ),
          TextFormField(
            initialValue: row.name,
            style: AppTypography.inputField,
            decoration:
                const InputDecoration(labelText: 'Solar Installation Name'),
            onChanged: (val) {
              row.name = val;
              onChanged();
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          _SolarResponsivePair(
            first: TextFormField(
              initialValue: row.capacityKw.toString(),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: AppTypography.inputField,
              decoration: const InputDecoration(labelText: 'Capacity (kW)'),
              onChanged: (val) {
                final parsed = double.tryParse(val) ?? 0;
                row.capacityKw = parsed < 0 ? 0 : parsed;
                onChanged();
              },
            ),
            second: TextFormField(
              initialValue: row.monthlyGenerationKwh.toString(),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: AppTypography.inputField,
              decoration:
                  const InputDecoration(labelText: 'Monthly Gen (kWh)'),
              onChanged: (val) {
                final parsed = double.tryParse(val) ?? 0;
                row.monthlyGenerationKwh = parsed < 0 ? 0 : parsed;
                onChanged();
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          LedgerCalcBadge(
            formula:
                '${row.monthlyGenerationKwh.toStringAsFixed(0)} kWh × ${row.factor} × 12 mo',
            result: '-${row.annualOffsetTons.toStringAsFixed(3)} tCO₂e/yr',
            color: AppColors.offset,
          ),
        ],
      ),
    );
  }
}

class _SolarResponsivePair extends StatelessWidget {
  final Widget first;
  final Widget second;

  const _SolarResponsivePair({required this.first, required this.second});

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
