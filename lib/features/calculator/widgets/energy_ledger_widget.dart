import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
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
    await AppBottomSheet.show<void>(
      context,
      builder: (_) => _EnergyActivityFormSheet(
        existing: existing,
        workspace: _workspace,
        energyProvider: _energyProvider,
      ),
    );
  }

  Future<void> _confirmDelete(EnergyActivity item) async {
    final confirmed = await AppConfirmDialog.show(
      context,
      title: 'Delete Energy Record?',
      message:
          'Delete meter "${item.meterNumber}" (${item.monthlyConsumptionKwh.toStringAsFixed(0)} kWh) for ${DateFormat('MMM yyyy').format(item.reportingMonth)}?',
      confirmLabel: 'Delete',
      destructive: true,
    );

    if (!confirmed || !mounted) return;
    final res = await _energyProvider.deleteEnergy(item.id);
    if (!mounted) return;
    if (res.success) {
      AppSnackBar.success(context, res.message ?? 'Energy record deleted.');
    } else {
      AppSnackBar.error(context, res.message ?? 'Failed to delete record.');
    }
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
        LedgerHeader(
          icon: Icons.bolt_rounded,
          title: 'Electricity & Energy',
          subtitle: 'Scope 2 · CEA Factor: 0.792 kg/kWh',
          accentColor: AppColors.scope2,
          accentBackground: AppColors.scope2Light,
          addLabel: 'Add Meter',
          onAdd: canCreate ? () => _openFormSheet() : null,
          onRefresh: _energyProvider.isLoading ? null : _energyProvider.load,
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
          label: 'Saved Energy Records (${items.length})',
          value: '${totalTons.toStringAsFixed(3)} tCO₂e / mo',
          color: AppColors.scope2,
        ),
        const SizedBox(height: AppSpacing.md),

        if (_energyProvider.isLoading && items.isEmpty)
          const AppStateView.loading(title: 'Loading energy meters...')
        else if (_energyProvider.errorMessage != null && items.isEmpty)
          LedgerNoticeBanner(
            message: _energyProvider.errorMessage!,
            isError: true,
            onRetry: _energyProvider.load,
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
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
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
            const SizedBox(height: AppSpacing.md),
            LedgerAddMoreButton(
              onPressed: () => _openFormSheet(),
              label: 'Add Another Meter Entry',
              color: AppColors.primary,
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
        LedgerHeader(
          icon: Icons.bolt_rounded,
          title: 'Electricity & Energy',
          subtitle: 'Scope 2 · CEA Factor: 0.792 kg/kWh',
          accentColor: AppColors.scope2,
          accentBackground: AppColors.scope2Light,
          addLabel: 'Add Meter',
          onAdd: _addLegacyGuestRow,
        ),
        const SizedBox(height: AppSpacing.md),
        LedgerSummaryPill(
          label: 'Purchased Power Scope 2 Total',
          value: '${totalTons.toStringAsFixed(2)} tCO₂e / yr',
          color: AppColors.scope2,
        ),
        const SizedBox(height: AppSpacing.md),
        if (_engine.energyRows.isEmpty)
          LedgerEmptyState(
            icon: Icons.bolt_outlined,
            message: 'No energy meters logged yet.',
            onAdd: _addLegacyGuestRow,
            buttonLabel: 'Add Meter',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _engine.energyRows.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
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
          const SizedBox(height: AppSpacing.md),
          LedgerAddMoreButton(
            onPressed: _addLegacyGuestRow,
            label: 'Add Another Meter Entry',
            color: AppColors.primary,
          ),
        ],
      ],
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

  static String _sourceLabel(String source) {
    switch (source) {
      case 'purchased-grid':
        return 'Purchased Grid';
      case 'coal-power':
        return 'Coal / Thermal Power';
      case 'natural-gas':
        return 'Natural Gas / Co-Gen';
      case 'solar-power':
        return 'Purchased Solar';
      case 'wind-power':
        return 'Purchased Wind';
      default:
        return source;
    }
  }

  @override
  Widget build(BuildContext context) {
    final monthLabel = DateFormat('MMM yyyy').format(item.reportingMonth);
    final isScope1 = item.scope == 'Scope 1';
    final isOffset = item.scope != 'Scope 1' && item.scope != 'Scope 2';
    final scopeColor = isScope1
        ? AppColors.scope1
        : (isOffset ? AppColors.offset : AppColors.scope2);
    final scopeTone = isScope1
        ? AppBadgeTone.warning
        : (isOffset ? AppBadgeTone.success : AppBadgeTone.info);
    final kwhFormatted = NumberFormat('#,##0.##').format(item.monthlyConsumptionKwh);

    return LedgerRecordCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LedgerRecordHeaderRow(
            badges: [
              AppBadge(
                label: '#$index · ${item.scope}',
                tone: scopeTone,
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
                      item.meterNumber,
                      style: AppTypography.titleMedium.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_sourceLabel(item.energySource)} · $kwhFormatted kWh/mo',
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
                      color: scopeColor,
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
            'Calc: $kwhFormatted kWh × ${item.factor} kg/kWh',
            style: AppTypography.meta.copyWith(color: AppColors.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.sm),
          RecordAttachmentsButton(
            title: '${item.meterNumber} ($monthLabel)',
            module: AppModule.energy,
            attachmentKind: AttachmentKind.energyBill,
            relatedTable: 'energy_activities',
            relatedRecordId: item.id,
            reportingPeriodId: item.reportingPeriodId,
          ),
        ],
      ),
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
    AppSnackBar.success(context, res.message ?? 'Energy record saved.');
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final monthFmt = DateFormat('MMMM yyyy');

    return AppBottomSheet(
      title: isEdit ? 'Edit Energy Meter' : 'Add Energy Meter',
      subtitle: 'Diesel generators are tracked separately under Generators',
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
              label: 'Energy Source Type',
              value: _energySource,
              requiredField: true,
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
              controller: _meterCtrl,
              label: 'Meter Number / Name',
              hintText: 'e.g. Main Campus Substation',
              requiredField: true,
              textInputAction: TextInputAction.next,
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Meter number or name is required';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _kwhCtrl,
              label: 'Monthly Consumption (kWh)',
              hintText: 'e.g. 12500',
              requiredField: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.next,
              validator: (v) => ActivityValidators.validateNonNegativeDouble(
                v,
                label: 'Monthly kWh',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _notesCtrl,
              label: 'Notes (Optional)',
              hintText: 'Tariff category, building wing, or billing note',
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (!_isSaving) _save();
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton.primary(
              label: isEdit ? 'Update Energy Record' : 'Save Energy Record',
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

  @override
  Widget build(BuildContext context) {
    final hasFile = widget.row.billFileName != null;

    return LedgerRecordCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LedgerRecordHeaderRow(
            badges: [
              AppBadge(
                label: 'Meter #${widget.index}',
                tone: AppBadgeTone.info,
              ),
            ],
            onDelete: widget.onDelete,
          ),
          AppDropdownField<String>(
            label: 'Energy Source Type',
            value: const [
              'purchased-grid',
              'natural-gas',
              'coal-power',
              'solar-power',
              'wind-power',
            ].contains(widget.row.type)
                ? widget.row.type
                : 'purchased-grid',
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
          const SizedBox(height: AppSpacing.sm),
          LayoutBuilder(
            builder: (context, constraints) {
              final sourceField = TextFormField(
                initialValue: widget.row.source,
                style: AppTypography.inputField,
                decoration:
                    const InputDecoration(labelText: 'Substation / Meter Name'),
                onChanged: (val) {
                  widget.row.source = val;
                  widget.onChanged();
                },
              );
              final kwhField = TextFormField(
                initialValue: widget.row.monthlyKwh.toString(),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: AppTypography.inputField,
                decoration: const InputDecoration(labelText: 'Monthly kWh'),
                onChanged: (val) {
                  final parsed = double.tryParse(val) ?? 0;
                  widget.row.monthlyKwh = parsed < 0 ? 0 : parsed;
                  widget.onChanged();
                },
              );

              if (constraints.maxWidth < 310) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    sourceField,
                    const SizedBox(height: AppSpacing.sm),
                    kwhField,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: sourceField),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: kwhField),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Material(
            color: hasFile ? AppColors.primaryLight : AppColors.lightBg,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: InkWell(
              onTap: _pickBill,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs + 2,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: hasFile
                        ? AppColors.primary.withValues(alpha: 0.45)
                        : AppColors.borderSubtle,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      hasFile
                          ? Icons.check_circle_rounded
                          : Icons.receipt_long_outlined,
                      size: 17,
                      color:
                          hasFile ? AppColors.primary : AppColors.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        widget.row.billFileName ??
                            'Attach Electricity Bill (PDF/IMG)',
                        style: AppTypography.bodySmall.copyWith(
                          fontWeight: FontWeight.w500,
                          color: hasFile
                              ? AppColors.primaryDark
                              : AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (hasFile)
                      IconButton(
                        tooltip: 'Remove attachment',
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: AppColors.error,
                        ),
                        onPressed: () {
                          setState(() {
                            widget.row.billFileName = null;
                            widget.row.billAttachmentPath = null;
                          });
                          widget.onChanged();
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          LedgerCalcBadge(
            formula:
                '${widget.row.monthlyKwh.toStringAsFixed(0)} kWh × ${widget.row.factor} × 12',
            result: '${widget.row.annualTons.toStringAsFixed(3)} tCO₂e/yr',
            color: AppColors.scope2,
          ),
        ],
      ),
    );
  }
}
