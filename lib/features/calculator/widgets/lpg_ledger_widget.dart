import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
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
    await AppBottomSheet.show<void>(
      context,
      builder: (_) => _LpgActivityFormSheet(
        existing: existing,
        workspace: _workspace,
        lpgProvider: _lpgProvider,
      ),
    );
  }

  Future<void> _confirmDelete(LpgActivity item) async {
    final confirmed = await AppConfirmDialog.show(
      context,
      title: 'Delete LPG Record?',
      message:
          'Delete "${item.displayLocation}" (${item.cylinderCount.toStringAsFixed(1)} cyl × ${item.cylinderWeightKg.toStringAsFixed(1)} kg) for ${DateFormat('MMM yyyy').format(item.reportingMonth)}?',
      confirmLabel: 'Delete',
      destructive: true,
    );

    if (!confirmed || !mounted) return;
    final res = await _lpgProvider.deleteLpg(item.id);
    if (!mounted) return;
    if (res.success) {
      AppSnackBar.success(context, res.message ?? 'LPG record deleted.');
    } else {
      AppSnackBar.error(context, res.message ?? 'Failed to delete record.');
    }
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
        LedgerHeader(
          icon: Icons.outdoor_grill_rounded,
          title: 'LPG Dining & Mess',
          subtitle: 'Scope 1 · Factor: 2.988 kg/kg',
          accentColor: AppColors.scope1,
          accentBackground: AppColors.scope1Light,
          addLabel: 'Add LPG',
          onAdd: canCreate ? () => _openFormSheet() : null,
          onRefresh: _lpgProvider.isLoading ? null : _lpgProvider.load,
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
          label: 'Saved LPG Records (${items.length})',
          value: '${totalTons.toStringAsFixed(3)} tCO₂e / mo',
          color: AppColors.scope1,
        ),
        const SizedBox(height: AppSpacing.md),

        if (_lpgProvider.isLoading && items.isEmpty)
          const AppStateView.loading(title: 'Loading LPG dining records...')
        else if (_lpgProvider.errorMessage != null && items.isEmpty)
          LedgerNoticeBanner(
            message: _lpgProvider.errorMessage!,
            isError: true,
            onRetry: _lpgProvider.load,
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
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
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
            const SizedBox(height: AppSpacing.md),
            LedgerAddMoreButton(
              onPressed: () => _openFormSheet(),
              label: 'Add Another LPG Facility',
              color: AppColors.primary,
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
        LedgerHeader(
          icon: Icons.outdoor_grill_rounded,
          title: 'LPG Dining & Mess',
          subtitle: 'Scope 1 · Factor: 2.988 kg/kg',
          accentColor: AppColors.scope1,
          accentBackground: AppColors.scope1Light,
          addLabel: 'Add LPG',
          onAdd: _addLegacyGuestRow,
        ),
        const SizedBox(height: AppSpacing.md),
        LedgerSummaryPill(
          label: 'LPG Kitchens Scope 1 Total',
          value: '${totalTons.toStringAsFixed(2)} tCO₂e / yr',
          color: AppColors.scope1,
        ),
        const SizedBox(height: AppSpacing.md),
        if (_engine.lpgRows.isEmpty)
          LedgerEmptyState(
            icon: Icons.outdoor_grill_outlined,
            message: 'No LPG kitchen rows logged yet.',
            onAdd: _addLegacyGuestRow,
            buttonLabel: 'Add LPG Entry',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _engine.lpgRows.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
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
          const SizedBox(height: AppSpacing.md),
          LedgerAddMoreButton(
            onPressed: _addLegacyGuestRow,
            label: 'Add Another LPG Facility',
            color: AppColors.primary,
          ),
        ],
      ],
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
    final cylFormatted = item.cylinderCount % 1 == 0
        ? item.cylinderCount.toStringAsFixed(0)
        : item.cylinderCount.toStringAsFixed(1);
    final weightFormatted = item.cylinderWeightKg % 1 == 0
        ? item.cylinderWeightKg.toStringAsFixed(0)
        : item.cylinderWeightKg.toStringAsFixed(1);
    final totalKgFormatted = NumberFormat('#,##0.##').format(item.totalLpgKg);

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
                      item.displayLocation,
                      style: AppTypography.titleMedium.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$cylFormatted cyl × $weightFormatted kg = $totalKgFormatted kg LPG',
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
    AppSnackBar.success(context, res.message ?? 'LPG record saved.');
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final monthFmt = DateFormat('MMMM yyyy');

    return AppBottomSheet(
      title: isEdit ? 'Edit LPG Record' : 'Add LPG Record',
      subtitle: 'Log kitchen or canteen cylinder usage for Scope 1 accounting',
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
              label: 'Kitchen Location Preset',
              value: _locationKey,
              requiredField: true,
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
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                controller: _customLocationCtrl,
                label: 'Custom Dining Facility Name',
                hintText: 'e.g. Sports Complex Pantry',
                requiredField: true,
                textInputAction: TextInputAction.next,
                validator: (v) {
                  if (_locationKey == 'other' &&
                      (v == null || v.trim().isEmpty)) {
                    return 'Custom dining location name is required';
                  }
                  return null;
                },
              ),
            ],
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
            _LpgResponsivePair(
              first: AppTextField(
                controller: _cylindersCtrl,
                label: 'Cylinders / Month',
                hintText: 'e.g. 15',
                requiredField: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                validator: (v) => ActivityValidators.validateNonNegativeDouble(
                  v,
                  label: 'Cylinder count',
                ),
              ),
              second: AppTextField(
                controller: _weightCtrl,
                label: 'Weight / Cyl (kg)',
                hintText: 'e.g. 19',
                requiredField: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                validator: (v) => ActivityValidators.validateNonNegativeDouble(
                  v,
                  min: 0.1,
                  label: 'Cylinder weight',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _notesCtrl,
              label: 'Notes (Optional)',
              hintText: 'Vendor bill reference or kitchen note',
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (!_isSaving) _save();
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton.primary(
              label: isEdit ? 'Save Changes' : 'Save LPG Entry',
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
  static const _allowedKeys = [
    'boys-hostel-mess',
    'girls-hostel-mess',
    'canteen',
    'faculty-dining',
    'other',
  ];

  @override
  Widget build(BuildContext context) {
    final currentKey = _allowedKeys.contains(widget.row.locationKey)
        ? widget.row.locationKey
        : 'other';

    return LedgerRecordCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LedgerRecordHeaderRow(
            badges: [
              AppBadge(
                label: 'LPG Station #${widget.index}',
                tone: AppBadgeTone.warning,
              ),
            ],
            onDelete: widget.onDelete,
          ),
          AppDropdownField<String>(
            label: 'Kitchen Location Preset',
            value: currentKey,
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
              if (val != null) {
                setState(() => widget.row.locationKey = val);
                widget.onChanged();
              }
            },
          ),
          if (currentKey == 'other') ...[
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              initialValue: widget.row.customLocation,
              style: AppTypography.inputField,
              decoration:
                  const InputDecoration(labelText: 'Custom Dining Facility Name'),
              onChanged: (val) {
                widget.row.customLocation = val;
                widget.onChanged();
              },
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          _LpgResponsivePair(
            first: TextFormField(
              initialValue: widget.row.cylinders.toString(),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: AppTypography.inputField,
              decoration: const InputDecoration(labelText: 'Cylinders / Month'),
              onChanged: (val) {
                final parsed = double.tryParse(val) ?? 0;
                widget.row.cylinders = parsed < 0 ? 0 : parsed;
                widget.onChanged();
              },
            ),
            second: TextFormField(
              initialValue: widget.row.weight.toString(),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: AppTypography.inputField,
              decoration: const InputDecoration(labelText: 'Weight / Cyl (kg)'),
              onChanged: (val) {
                final parsed = double.tryParse(val) ?? 0;
                widget.row.weight = parsed < 0 ? 0 : parsed;
                widget.onChanged();
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          LedgerCalcBadge(
            formula:
                '${widget.row.cylinders.toStringAsFixed(0)} cyl × ${widget.row.weight.toStringAsFixed(1)} kg × 2.988',
            result: '${widget.row.annualTons.toStringAsFixed(3)} tCO₂e/yr',
            color: AppColors.scope1,
          ),
        ],
      ),
    );
  }
}

class _LpgResponsivePair extends StatelessWidget {
  final Widget first;
  final Widget second;

  const _LpgResponsivePair({required this.first, required this.second});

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
