import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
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
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _VehicleActivityFormSheet(
        existing: existing,
        workspace: _workspace,
        vehicleProvider: _vehicleProvider,
      ),
    );
  }

  Future<void> _confirmDelete(VehicleActivity item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Vehicle Record?'),
        content: Text(
          'Delete ${item.vehicleCount} × ${item.vehicleType.toUpperCase()} (${item.fuelType}) for ${DateFormat('MMM yyyy').format(item.reportingMonth)}?',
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
    final res = await _vehicleProvider.deleteVehicle(item.id);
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
        _buildHeader(
          onAdd: canCreate ? () => _openFormSheet() : null,
          onRefresh: _vehicleProvider.isLoading ? null : _vehicleProvider.load,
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
              'No active reporting period is selected for this institution. Tap the green workspace bar above and create a reporting period (e.g. FY 2026-27) first.',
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
          label: 'Saved Vehicle Records (${items.length})',
          value:
              '${totalTons.toStringAsFixed(3)} tCO₂e / mo (S1: ${s1Tons.toStringAsFixed(2)}t · S3: ${s3Tons.toStringAsFixed(2)}t)',
          color: const Color(0xFF0F172A),
        ),
        const SizedBox(height: 16),

        if (_vehicleProvider.isLoading && items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_vehicleProvider.errorMessage != null && items.isEmpty)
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
                  _vehicleProvider.errorMessage!,
                  style: const TextStyle(
                    color: Color(0xFF991B1B),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _vehicleProvider.load,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Retry'),
                ),
              ],
            ),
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
            separatorBuilder: (_, _) => const LedgerCardDivider(),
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
            const SizedBox(height: 16),
            LedgerAddMoreButton(
              onPressed: () => _openFormSheet(),
              label: 'Add Another Vehicle Entry',
              color: const Color(0xFF0F172A),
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
        _buildHeader(onAdd: _addLegacyGuestRow),
        const SizedBox(height: 14),
        LedgerSummaryPill(
          label: 'Total Vehicle Footprint',
          value:
              '${totalTons.toStringAsFixed(2)} tCO₂e / yr (S1: ${s1Tons.toStringAsFixed(1)}t · S3: ${s3Tons.toStringAsFixed(1)}t)',
          color: const Color(0xFF0F172A),
        ),
        const SizedBox(height: 16),
        if (_engine.vehicles.isEmpty)
          LedgerEmptyState(
            icon: Icons.directions_car_outlined,
            message: 'No vehicles logged.',
            onAdd: _addLegacyGuestRow,
            buttonLabel: 'Add Vehicle Entry',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _engine.vehicles.length,
            separatorBuilder: (_, _) => const LedgerCardDivider(),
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
          const SizedBox(height: 16),
          LedgerAddMoreButton(
            onPressed: _addLegacyGuestRow,
            label: 'Add Another Vehicle Entry',
            color: const Color(0xFF0F172A),
          ),
        ],
      ],
    );
  }

  Widget _buildHeader({
    VoidCallback? onAdd,
    VoidCallback? onRefresh,
  }) {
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
                  'Add Entry',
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
                    Icons.directions_car_rounded,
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
                        'Vehicle Fleet & Commute',
                        style: AppTypography.titleMedium.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Scope 1 (Fleet) & Scope 3 (Commuter)',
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
                'Vehicle #$index · ${item.scope}',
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
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                monthLabel,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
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
          '${item.vehicleCount} × ${item.vehicleType.toUpperCase()} (${item.fuelType.toUpperCase()}) • ${item.ownershipType}',
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          '${item.distanceKmPerDay.toStringAsFixed(1)} km/day × ${item.operatingDaysPerMonth} operating days/mo',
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
              '${item.vehicleCount} × ${item.distanceKmPerDay.toStringAsFixed(0)} km/day × ${item.operatingDaysPerMonth}d × ${item.factor}',
          result: '${item.monthlyTons.toStringAsFixed(3)} tCO₂e/mo',
          color: const Color(0xFF0F172A),
        ),
      ],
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

  static const _fieldStyle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.dark,
  );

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
                    isEdit ? 'Edit Vehicle Entry' : 'Add Vehicle Entry',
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
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _vehicleType,
                          style: _fieldStyle,
                          decoration: buildLedgerInputDeco('Vehicle Type'),
                          items: const [
                            DropdownMenuItem(value: 'car', child: Text('Car')),
                            DropdownMenuItem(value: 'bus', child: Text('Bus')),
                            DropdownMenuItem(value: 'van', child: Text('Van')),
                            DropdownMenuItem(
                              value: 'bike',
                              child: Text('Motorcycle/Bike'),
                            ),
                            DropdownMenuItem(
                              value: 'truck',
                              child: Text('Truck'),
                            ),
                            DropdownMenuItem(
                              value: 'auto-rickshaw',
                              child: Text('Auto Rickshaw'),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) setState(() => _vehicleType = val);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _fuelType,
                          style: _fieldStyle,
                          decoration: buildLedgerInputDeco('Fuel Type'),
                          items: const [
                            DropdownMenuItem(
                              value: 'petrol',
                              child: Text('Petrol'),
                            ),
                            DropdownMenuItem(
                              value: 'diesel',
                              child: Text('Diesel'),
                            ),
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
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _ownershipType,
                    style: _fieldStyle,
                    decoration: buildLedgerInputDeco('Ownership Allocation'),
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
                          controller: _countCtrl,
                          keyboardType: TextInputType.number,
                          style: _fieldStyle,
                          decoration: buildLedgerInputDeco('Vehicle Count'),
                          validator: (v) =>
                              ActivityValidators.validateNonNegativeInt(
                            v,
                            label: 'Vehicle count',
                            min: 1,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: _distanceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: _fieldStyle,
                          decoration: buildLedgerInputDeco('Dist (km/day)'),
                          validator: (v) =>
                              ActivityValidators.validateNonNegativeDouble(
                            v,
                            label: 'Distance',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: _daysCtrl,
                          keyboardType: TextInputType.number,
                          style: _fieldStyle,
                          decoration: buildLedgerInputDeco('Days / Month'),
                          validator: (v) =>
                              ActivityValidators.validateNonNegativeInt(
                            v,
                            label: 'Operating days',
                            min: 0,
                            max: 31,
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
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      isEdit ? 'Update Vehicle Record' : 'Save Vehicle Record',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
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
                'Vehicle #$index · ${row.scope}',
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
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: row.type,
                style: _fieldStyle,
                decoration: buildLedgerInputDeco('Vehicle Type'),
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
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: row.fuel,
                style: _fieldStyle,
                decoration: buildLedgerInputDeco('Fuel Type'),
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
          ],
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: row.ownership,
          style: _fieldStyle,
          decoration: buildLedgerInputDeco('Ownership Allocation'),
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
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                initialValue: row.count.toInt().toString(),
                keyboardType: TextInputType.number,
                style: _fieldStyle,
                decoration: buildLedgerInputDeco('Count (Vehicles)'),
                onChanged: (val) {
                  final parsed = double.tryParse(val) ?? 0;
                  row.count = parsed < 0 ? 0 : parsed;
                  onChanged();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                initialValue: row.distanceKmPerDay.toString(),
                keyboardType: TextInputType.number,
                style: _fieldStyle,
                decoration: buildLedgerInputDeco('Avg Dist (km/day)'),
                onChanged: (val) {
                  final parsed = double.tryParse(val) ?? 0;
                  row.distanceKmPerDay = parsed < 0 ? 0 : parsed;
                  onChanged();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LedgerCalcBadge(
          formula:
              '${row.count.toInt()} × ${row.distanceKmPerDay.toStringAsFixed(0)} km/day × ${row.factor} factor',
          result: '${row.annualTons.toStringAsFixed(3)} tCO₂e/yr',
          color: const Color(0xFF0F172A),
        ),
      ],
    );
  }
}
