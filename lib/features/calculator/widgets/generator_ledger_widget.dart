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
    await AppBottomSheet.show<void>(
      context,
      builder: (_) => _GeneratorActivityFormSheet(
        existing: existing,
        workspace: _workspace,
        generatorProvider: _generatorProvider,
      ),
    );
  }

  Future<void> _confirmDelete(GeneratorActivity item) async {
    final confirmed = await AppConfirmDialog.show(
      context,
      title: 'Delete Generator Record?',
      message:
          'Delete "${item.generatorType}" (${item.monthlyFuelConsumptionLitres.toStringAsFixed(0)} L) for ${DateFormat('MMM yyyy').format(item.reportingMonth)}?',
      confirmLabel: 'Delete',
      destructive: true,
    );

    if (!confirmed || !mounted) return;
    final res = await _generatorProvider.deleteGenerator(item.id);
    if (!mounted) return;
    if (res.success) {
      AppSnackBar.success(context, res.message ?? 'Generator record deleted.');
    } else {
      AppSnackBar.error(context, res.message ?? 'Failed to delete record.');
    }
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
        LedgerHeader(
          icon: Icons.electrical_services_rounded,
          title: 'Diesel Generators',
          subtitle: 'Scope 1 · Direct Fuel Factor: 2.684 kg/L',
          accentColor: AppColors.scope1,
          accentBackground: AppColors.scope1Light,
          addLabel: 'Add GenSet',
          onAdd: canCreate ? () => _openFormSheet() : null,
          onRefresh:
              _generatorProvider.isLoading ? null : _generatorProvider.load,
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
          label: 'Saved Generator Records (${items.length})',
          value: '${totalTons.toStringAsFixed(3)} tCO₂e / mo',
          color: AppColors.scope1,
        ),
        const SizedBox(height: AppSpacing.md),

        if (_generatorProvider.isLoading && items.isEmpty)
          const AppStateView.loading(title: 'Loading generator records...')
        else if (_generatorProvider.errorMessage != null && items.isEmpty)
          LedgerNoticeBanner(
            message: _generatorProvider.errorMessage!,
            isError: true,
            onRetry: _generatorProvider.load,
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
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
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
            const SizedBox(height: AppSpacing.md),
            LedgerAddMoreButton(
              onPressed: () => _openFormSheet(),
              label: 'Add Another Generator',
              color: AppColors.primary,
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
        LedgerHeader(
          icon: Icons.electrical_services_rounded,
          title: 'Diesel Generators',
          subtitle: 'Scope 1 · Direct Fuel Factor: 2.684 kg/L',
          accentColor: AppColors.scope1,
          accentBackground: AppColors.scope1Light,
          addLabel: 'Add GenSet',
          onAdd: _addLegacyGuestRow,
        ),
        const SizedBox(height: AppSpacing.md),
        LedgerSummaryPill(
          label: 'Generator Scope 1 Total',
          value: '${totalTons.toStringAsFixed(2)} tCO₂e / yr',
          color: AppColors.scope1,
        ),
        const SizedBox(height: AppSpacing.md),
        if (_engine.generators.isEmpty)
          LedgerEmptyState(
            icon: Icons.electrical_services_outlined,
            message: 'No generators logged yet.',
            onAdd: _addLegacyGuestRow,
            buttonLabel: 'Add GenSet',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _engine.generators.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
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
          const SizedBox(height: AppSpacing.md),
          LedgerAddMoreButton(
            onPressed: _addLegacyGuestRow,
            label: 'Add Another Generator',
            color: AppColors.primary,
          ),
        ],
      ],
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

  static String _fuelLabel(String fuel) {
    switch (fuel) {
      case 'diesel':
        return 'Diesel';
      case 'petrol':
        return 'Petrol';
      case 'natural-gas':
        return 'Natural Gas';
      default:
        return fuel;
    }
  }

  @override
  Widget build(BuildContext context) {
    final monthLabel = DateFormat('MMM yyyy').format(item.reportingMonth);
    final litresFormatted =
        NumberFormat('#,##0.##').format(item.monthlyFuelConsumptionLitres);

    return LedgerRecordCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LedgerRecordHeaderRow(
            badges: [
              AppBadge(
                label: '#$index · ${item.scope}',
                tone: AppBadgeTone.warning,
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
                      item.generatorType,
                      style: AppTypography.titleMedium.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_fuelLabel(item.fuelType)} · $litresFormatted L/mo',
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
                      color: AppColors.scope1,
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
            'Calc: $litresFormatted L × ${item.factor} kg/L',
            style: AppTypography.meta.copyWith(color: AppColors.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.sm),
          RecordAttachmentsButton(
            title: '${item.generatorType} ($monthLabel)',
            module: AppModule.generators,
            attachmentKind: AttachmentKind.generatorBill,
            relatedTable: 'generator_activities',
            relatedRecordId: item.id,
            reportingPeriodId: item.reportingPeriodId,
          ),
        ],
      ),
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
    AppSnackBar.success(context, res.message ?? 'Generator record saved.');
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final monthFmt = DateFormat('MMMM yyyy');

    return AppBottomSheet(
      title: isEdit ? 'Edit Generator Record' : 'Add Generator Record',
      subtitle: 'Log backup generator fuel consumption for Scope 1 accounting',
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
              label: 'Generator Location / Name',
              hintText: 'e.g. Central Campus Substation DG',
              requiredField: true,
              textInputAction: TextInputAction.next,
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Generator location or name is required';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            AppDropdownField<String>(
              label: 'Fuel Type',
              value: _fuelType,
              requiredField: true,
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
              controller: _litresCtrl,
              label: 'Monthly Fuel (Litres)',
              hintText: 'e.g. 450',
              requiredField: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.next,
              validator: (v) => ActivityValidators.validateNonNegativeDouble(
                v,
                label: 'Fuel consumption',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _notesCtrl,
              label: 'Notes (Optional)',
              hintText: 'Capacity kVA, runtime hours, or logbook note',
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (!_isSaving) _save();
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton.primary(
              label:
                  isEdit ? 'Update Generator Record' : 'Save Generator Record',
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
                label: 'Generator #${widget.index}',
                tone: AppBadgeTone.warning,
              ),
            ],
            onDelete: widget.onDelete,
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final locationField = TextFormField(
                initialValue: widget.row.location,
                style: AppTypography.inputField,
                decoration: const InputDecoration(labelText: 'Location / Name'),
                onChanged: (val) {
                  widget.row.location = val;
                  widget.onChanged();
                },
              );
              final litresField = TextFormField(
                initialValue: widget.row.monthlyDieselLitres.toString(),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: AppTypography.inputField,
                decoration: const InputDecoration(labelText: 'Diesel (L/mo)'),
                onChanged: (val) {
                  final parsed = double.tryParse(val) ?? 0;
                  widget.row.monthlyDieselLitres = parsed < 0 ? 0 : parsed;
                  widget.onChanged();
                },
              );

              if (constraints.maxWidth < 310) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    locationField,
                    const SizedBox(height: AppSpacing.sm),
                    litresField,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: locationField),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: litresField),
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
                            'Attach Diesel Slip / Bill (PDF/IMG)',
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
                '${widget.row.monthlyDieselLitres.toStringAsFixed(0)} L × 2.684 × 12 mo',
            result: '${widget.row.annualTons.toStringAsFixed(3)} tCO₂e/yr',
            color: AppColors.scope1,
          ),
        ],
      ),
    );
  }
}
