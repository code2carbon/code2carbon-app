import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../../members/models/member_models.dart';
import '../models/ledger_models.dart';
import '../models/vehicle_activity_model.dart';
import '../providers/vehicle_provider.dart';
import '../services/activity_validators.dart';
import '../services/calculator_engine.dart';
import 'ledger_shared_widgets.dart';

class VehicleLedgerWidget extends StatefulWidget {
  const VehicleLedgerWidget({super.key});

  @override
  State<VehicleLedgerWidget> createState() => _VehicleLedgerWidgetState();
}

class _VehicleLedgerWidgetState extends State<VehicleLedgerWidget> {
  final _engine = CalculatorEngine();
  final _workspace = WorkspaceProvider();
  final _vehicleProvider = VehicleProvider();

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

  void _onWorkspaceChanged() {
    _syncProvider();
  }

  void _syncProvider() {
    if (_workspace.hasActiveWorkspace) {
      _vehicleProvider.syncWithWorkspace(_workspace);
    }
  }

  void _addLegacyGuestRow() {
    final newId = 'v_${DateTime.now().millisecondsSinceEpoch}';
    _engine.addVehicle(
      VehicleRow(
        id: newId,
        type: 'car',
        fuel: 'petrol',
        ownership: 'staff-owned',
        count: 5,
        distanceKmPerDay: 20.0,
      ),
    );
  }

  Future<void> _openFormSheet({VehicleActivity? existing}) async {
    await AppBottomSheet.show<void>(
      context,
      builder: (_) => _VehicleActivityFormSheet(
        existing: existing,
        workspace: _workspace,
        vehicleProvider: _vehicleProvider,
      ),
    );
  }

  Future<void> _confirmDelete(VehicleActivity item) async {
    final confirmed = await AppConfirmDialog.show(
      context,
      title: 'Delete Vehicle Record?',
      message:
          'Delete ${item.vehicleCount} × ${item.vehicleType.toUpperCase()} (${item.fuelType}) for ${DateFormat('MMM yyyy').format(item.reportingMonth)}?',
      confirmLabel: 'Delete',
      destructive: true,
    );

    if (!confirmed || !mounted) return;
    final res = await _vehicleProvider.deleteVehicle(item.id);
    if (!mounted) return;
    if (res.success) {
      AppSnackBar.success(context, res.message ?? 'Vehicle record deleted.');
    } else {
      AppSnackBar.error(context, res.message ?? 'Failed to delete record.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_workspace, _vehicleProvider, _engine]),
      builder: (context, _) {
        if (_workspace.hasActiveWorkspace) {
          return _buildSupabaseLedger();
        }
        return _buildGuestPreviewLedger();
      },
    );
  }

  Widget _buildSupabaseLedger() {
    final items = _vehicleProvider.items;
    final hasPeriod = _workspace.activePeriod != null;
    final canCreate = hasPeriod && _workspace.canCreate(AppModule.vehicles);
    final canUpdate = _workspace.canUpdate(AppModule.vehicles);
    final canDelete = _workspace.canDelete(AppModule.vehicles);
    final totalTons = _vehicleProvider.totalMonthlyTons;
    final s1Tons = _vehicleProvider.scope1MonthlyTons;
    final s3Tons = _vehicleProvider.scope3MonthlyTons;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LedgerHeader(
          icon: Icons.directions_car_rounded,
          title: 'Vehicle Fleet & Commute',
          subtitle: 'Scope 1 (Fleet) & Scope 3 (Commuter)',
          accentColor: AppColors.scope1,
          accentBackground: AppColors.scope1Light,
          addLabel: 'Add Entry',
          onAdd: canCreate ? () => _openFormSheet() : null,
          onRefresh: _vehicleProvider.isLoading ? null : _vehicleProvider.load,
        ),
        const SizedBox(height: AppSpacing.md),

        if (!hasPeriod) ...[
          const LedgerNoticeBanner(
            message:
                'No active reporting period is selected for this institution. Tap the workspace bar above and create a reporting period (e.g. FY 2026-27) first.',
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        LedgerSummaryPill(
          label: 'Saved Vehicle Records (${items.length})',
          value:
              '${totalTons.toStringAsFixed(3)} tCO₂e / mo (S1: ${s1Tons.toStringAsFixed(2)}t · S3: ${s3Tons.toStringAsFixed(2)}t)',
          color: AppColors.primary,
        ),
        const SizedBox(height: AppSpacing.md),

        if (_vehicleProvider.isLoading && items.isEmpty)
          const AppStateView.loading(title: 'Loading vehicle records...')
        else if (_vehicleProvider.errorMessage != null && items.isEmpty)
          LedgerNoticeBanner(
            message: _vehicleProvider.errorMessage!,
            isError: true,
            onRetry: _vehicleProvider.load,
          )
        else if (items.isEmpty)
          LedgerEmptyState(
            icon: Icons.directions_car_outlined,
            message:
                'No vehicle activities saved for ${_workspace.activePeriod?.name ?? 'this period'}.',
            onAdd: canCreate ? () => _openFormSheet() : () {},
            buttonLabel: canCreate ? 'Add Vehicle Entry' : 'No Entries Yet',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final item = items[index];
              return _PersistedVehicleCard(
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
              label: 'Add Another Vehicle Entry',
              color: AppColors.primary,
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildGuestPreviewLedger() {
    final totalTons = _engine.totalVehicleTonsAnnual;
    final s1Tons = _engine.vehicleScope1TonsAnnual;
    final s3Tons = _engine.vehicleScope3TonsAnnual;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LedgerHeader(
          icon: Icons.directions_car_rounded,
          title: 'Vehicle Fleet & Commute',
          subtitle: 'Scope 1 (Fleet) & Scope 3 (Commuter)',
          accentColor: AppColors.scope1,
          accentBackground: AppColors.scope1Light,
          addLabel: 'Add Entry',
          onAdd: _addLegacyGuestRow,
        ),
        const SizedBox(height: AppSpacing.md),
        LedgerSummaryPill(
          label: 'Total Vehicle Footprint',
          value:
              '${totalTons.toStringAsFixed(2)} tCO₂e / yr (S1: ${s1Tons.toStringAsFixed(1)}t · S3: ${s3Tons.toStringAsFixed(1)}t)',
          color: AppColors.primary,
        ),
        const SizedBox(height: AppSpacing.md),
        if (_engine.vehicles.isEmpty)
          LedgerEmptyState(
            icon: Icons.directions_car_outlined,
            message: 'No vehicles logged yet.',
            onAdd: _addLegacyGuestRow,
            buttonLabel: 'Add Vehicle Entry',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _engine.vehicles.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final row = _engine.vehicles[index];
              return _LegacyVehicleCard(
                row: row,
                index: index + 1,
                onDelete: () => _engine.removeVehicle(row.id),
                onChanged: () => _engine.refresh(),
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          LedgerAddMoreButton(
            onPressed: _addLegacyGuestRow,
            label: 'Add Another Vehicle Entry',
            color: AppColors.primary,
          ),
        ],
      ],
    );
  }
}

class _PersistedVehicleCard extends StatelessWidget {
  final VehicleActivity item;
  final int index;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _PersistedVehicleCard({
    required this.item,
    required this.index,
    this.onEdit,
    this.onDelete,
  });

  static String _titleCase(String raw) {
    return raw
        .split(RegExp(r'[\s-]+'))
        .where((part) => part.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final monthLabel = DateFormat('MMM yyyy').format(item.reportingMonth);
    final isScope1 = item.scope == 'Scope 1';
    final scopeColor = isScope1 ? AppColors.scope1 : AppColors.scope3;
    final distLabel = item.distanceKmPerDay % 1 == 0
        ? item.distanceKmPerDay.toStringAsFixed(0)
        : item.distanceKmPerDay.toStringAsFixed(1);

    return LedgerRecordCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LedgerRecordHeaderRow(
            badges: [
              AppBadge(
                label: '#$index · ${item.scope}',
                tone: isScope1 ? AppBadgeTone.warning : AppBadgeTone.info,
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
                      '${item.vehicleCount} × ${_titleCase(item.vehicleType)} (${_titleCase(item.fuelType)})',
                      style: AppTypography.titleMedium.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_titleCase(item.ownershipType)} · $distLabel km/day × ${item.operatingDaysPerMonth}d/mo',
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
            'Calc: ${item.vehicleCount} × $distLabel km/day × ${item.operatingDaysPerMonth}d × ${item.factor} kg/km',
            style: AppTypography.meta.copyWith(color: AppColors.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _VehicleActivityFormSheet extends StatefulWidget {
  final VehicleActivity? existing;
  final WorkspaceProvider workspace;
  final VehicleProvider vehicleProvider;

  const _VehicleActivityFormSheet({
    this.existing,
    required this.workspace,
    required this.vehicleProvider,
  });

  @override
  State<_VehicleActivityFormSheet> createState() =>
      _VehicleActivityFormSheetState();
}

class _VehicleActivityFormSheetState extends State<_VehicleActivityFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late String _vehicleType;
  late String _fuelType;
  late String _ownershipType;
  late TextEditingController _countCtrl;
  late TextEditingController _distanceCtrl;
  late TextEditingController _daysCtrl;
  late TextEditingController _notesCtrl;
  late List<DateTime> _availableMonths;
  late DateTime _selectedMonth;
  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _vehicleType = e?.vehicleType ?? 'car';
    _fuelType = e?.fuelType ?? 'petrol';
    _ownershipType = e?.ownershipType ?? 'institute-owned';
    _countCtrl = TextEditingController(text: '${e?.vehicleCount ?? 1}');
    _distanceCtrl = TextEditingController(
      text: '${e?.distanceKmPerDay ?? 25.0}',
    );
    _daysCtrl = TextEditingController(
      text: '${e?.operatingDaysPerMonth ?? 20}',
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
    _countCtrl.dispose();
    _distanceCtrl.dispose();
    _daysCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final input = VehicleActivityInput(
      vehicleType: _vehicleType,
      fuelType: _fuelType,
      ownershipType: _ownershipType,
      vehicleCount: int.parse(_countCtrl.text.trim()),
      distanceKmPerDay: double.parse(_distanceCtrl.text.trim()),
      operatingDaysPerMonth: int.parse(_daysCtrl.text.trim()),
      reportingMonth: _selectedMonth,
      notes: _notesCtrl.text.trim(),
    );

    final res = widget.existing == null
        ? await widget.vehicleProvider.createVehicle(input)
        : await widget.vehicleProvider.updateVehicle(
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
    AppSnackBar.success(context, res.message ?? 'Vehicle record saved.');
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final monthFmt = DateFormat('MMMM yyyy');

    return AppBottomSheet(
      title: isEdit ? 'Edit Vehicle Entry' : 'Add Vehicle Entry',
      subtitle: 'Log fleet or commuter distance for carbon calculation',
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
            _ResponsivePair(
              first: AppDropdownField<String>(
                label: 'Vehicle Type',
                value: _vehicleType,
                requiredField: true,
                items: const [
                  DropdownMenuItem(value: 'car', child: Text('Car')),
                  DropdownMenuItem(value: 'bus', child: Text('Bus')),
                  DropdownMenuItem(value: 'van', child: Text('Van')),
                  DropdownMenuItem(
                    value: 'bike',
                    child: Text('Motorcycle/Bike'),
                  ),
                  DropdownMenuItem(value: 'truck', child: Text('Truck')),
                  DropdownMenuItem(
                    value: 'auto-rickshaw',
                    child: Text('Auto Rickshaw'),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _vehicleType = val);
                },
              ),
              second: AppDropdownField<String>(
                label: 'Fuel Type',
                value: _fuelType,
                requiredField: true,
                items: const [
                  DropdownMenuItem(value: 'petrol', child: Text('Petrol')),
                  DropdownMenuItem(value: 'diesel', child: Text('Diesel')),
                  DropdownMenuItem(value: 'cng', child: Text('CNG')),
                  DropdownMenuItem(
                    value: 'electric',
                    child: Text('Electric (EV)'),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _fuelType = val);
                },
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppDropdownField<String>(
              label: 'Ownership Allocation',
              value: _ownershipType,
              requiredField: true,
              items: const [
                DropdownMenuItem(
                  value: 'institute-owned',
                  child: Text('Institute Owned (Scope 1/2)'),
                ),
                DropdownMenuItem(
                  value: 'staff-owned',
                  child: Text('Staff Owned (Scope 3)'),
                ),
                DropdownMenuItem(
                  value: 'student-owned',
                  child: Text('Student Owned (Scope 3)'),
                ),
                DropdownMenuItem(
                  value: 'other',
                  child: Text('Other Commuter (Scope 3)'),
                ),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _ownershipType = val);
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
            _ResponsivePair(
              first: AppTextField(
                controller: _countCtrl,
                label: 'Vehicle Count',
                hintText: 'e.g. 2',
                requiredField: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                validator: (v) => ActivityValidators.validateNonNegativeInt(
                  v,
                  label: 'Vehicle count',
                  min: 1,
                ),
              ),
              second: AppTextField(
                controller: _distanceCtrl,
                label: 'Dist (km/day)',
                hintText: 'e.g. 25',
                requiredField: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                validator: (v) => ActivityValidators.validateNonNegativeDouble(
                  v,
                  label: 'Distance',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _daysCtrl,
              label: 'Operating Days / Month',
              hintText: '0 to 31 days',
              requiredField: true,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              validator: (v) => ActivityValidators.validateNonNegativeInt(
                v,
                label: 'Operating days',
                min: 0,
                max: 31,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _notesCtrl,
              label: 'Notes (Optional)',
              hintText: 'Route, fleet group, or meter memo',
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (!_isSaving) _save();
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton.primary(
              label: isEdit ? 'Update Vehicle Record' : 'Save Vehicle Record',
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

class _LegacyVehicleCard extends StatelessWidget {
  final VehicleRow row;
  final int index;
  final VoidCallback onDelete;
  final VoidCallback onChanged;

  const _LegacyVehicleCard({
    required this.row,
    required this.index,
    required this.onDelete,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isScope1 = row.scope == 'Scope 1';
    final scopeColor = isScope1 ? AppColors.scope1 : AppColors.scope3;

    return LedgerRecordCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LedgerRecordHeaderRow(
            badges: [
              AppBadge(
                label: 'Vehicle #$index · ${row.scope}',
                tone: isScope1 ? AppBadgeTone.warning : AppBadgeTone.info,
              ),
            ],
            onDelete: onDelete,
          ),
          _ResponsivePair(
            first: AppDropdownField<String>(
              label: 'Vehicle Type',
              value: row.type,
              items: const [
                DropdownMenuItem(value: 'car', child: Text('Car')),
                DropdownMenuItem(value: 'bus', child: Text('Bus')),
                DropdownMenuItem(value: 'van', child: Text('Van')),
                DropdownMenuItem(
                  value: 'bike',
                  child: Text('Motorcycle/Bike'),
                ),
                DropdownMenuItem(value: 'truck', child: Text('Truck')),
                DropdownMenuItem(
                  value: 'auto-rickshaw',
                  child: Text('Auto Rickshaw'),
                ),
              ],
              onChanged: (val) {
                if (val != null) {
                  row.type = val;
                  onChanged();
                }
              },
            ),
            second: AppDropdownField<String>(
              label: 'Fuel Type',
              value: row.fuel,
              items: const [
                DropdownMenuItem(value: 'petrol', child: Text('Petrol')),
                DropdownMenuItem(value: 'diesel', child: Text('Diesel')),
                DropdownMenuItem(value: 'cng', child: Text('CNG')),
                DropdownMenuItem(
                  value: 'electric',
                  child: Text('Electric (EV)'),
                ),
              ],
              onChanged: (val) {
                if (val != null) {
                  row.fuel = val;
                  onChanged();
                }
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppDropdownField<String>(
            label: 'Ownership Allocation',
            value: row.ownership,
            items: const [
              DropdownMenuItem(
                value: 'institute-owned',
                child: Text('Institute Owned (Scope 1/2)'),
              ),
              DropdownMenuItem(
                value: 'staff-owned',
                child: Text('Staff Owned (Scope 3)'),
              ),
              DropdownMenuItem(
                value: 'student-owned',
                child: Text('Student Owned (Scope 3)'),
              ),
              DropdownMenuItem(
                value: 'other',
                child: Text('Other Commuter (Scope 3)'),
              ),
            ],
            onChanged: (val) {
              if (val != null) {
                row.ownership = val;
                onChanged();
              }
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          _ResponsivePair(
            first: TextFormField(
              initialValue: row.count.toInt().toString(),
              keyboardType: TextInputType.number,
              style: AppTypography.inputField,
              decoration: const InputDecoration(labelText: 'Count (Vehicles)'),
              onChanged: (val) {
                final parsed = double.tryParse(val) ?? 0;
                row.count = parsed < 0 ? 0 : parsed;
                onChanged();
              },
            ),
            second: TextFormField(
              initialValue: row.distanceKmPerDay.toString(),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: AppTypography.inputField,
              decoration: const InputDecoration(labelText: 'Avg Dist (km/day)'),
              onChanged: (val) {
                final parsed = double.tryParse(val) ?? 0;
                row.distanceKmPerDay = parsed < 0 ? 0 : parsed;
                onChanged();
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          LedgerCalcBadge(
            formula:
                '${row.count.toInt()} × ${row.distanceKmPerDay.toStringAsFixed(0)} km/day × ${row.factor} factor',
            result: '${row.annualTons.toStringAsFixed(3)} tCO₂e/yr',
            color: scopeColor,
          ),
        ],
      ),
    );
  }
}

class _ResponsivePair extends StatelessWidget {
  final Widget first;
  final Widget second;

  const _ResponsivePair({required this.first, required this.second});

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
