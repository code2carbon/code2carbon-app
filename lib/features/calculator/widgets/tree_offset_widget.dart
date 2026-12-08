import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/constants/emission_factors.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../../members/models/member_models.dart';
import '../models/ledger_models.dart';
import '../models/tree_activity_model.dart';
import '../providers/tree_provider.dart';
import '../services/activity_validators.dart';
import '../services/calculator_engine.dart';
import 'ledger_shared_widgets.dart';

const _kTreeGreen = Color(0xFF15803D);

class TreeOffsetWidget extends StatefulWidget {
  const TreeOffsetWidget({super.key});

  @override
  State<TreeOffsetWidget> createState() => _TreeOffsetWidgetState();
}

class _TreeOffsetWidgetState extends State<TreeOffsetWidget> {
  final _engine = CalculatorEngine();
  final _workspace = WorkspaceProvider();
  final _treeProvider = TreeProvider();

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
      _treeProvider.syncWithWorkspace(_workspace);
    }
  }

  void _addLegacyGuestRow() {
    final newId = 't_${DateTime.now().millisecondsSinceEpoch}';
    _engine.addTree(
      TreeOffsetRow(
        id: newId,
        speciesKey: 'neem',
        treeCount: 50,
      ),
    );
  }

  Future<void> _openFormSheet({TreeActivity? existing}) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TreeActivityFormSheet(
        existing: existing,
        treeProvider: _treeProvider,
      ),
    );
  }

  Future<void> _confirmDelete(TreeActivity item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Tree Grove?'),
        content: Text(
          'Delete "${item.displaySpecies}" (${item.treeCount} trees) from the active reporting period?',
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
    final res = await _treeProvider.deleteTree(item.id);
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
      listenable: Listenable.merge([_workspace, _treeProvider, _engine]),
      builder: (context, _) {
        if (_workspace.hasActiveWorkspace) {
          return _buildSupabaseLedger();
        }
        return _buildGuestPreviewLedger();
      },
    );
  }

  Widget _buildSupabaseLedger() {
    final items = _treeProvider.items;
    final hasPeriod = _workspace.activePeriod != null;
    final canCreate = hasPeriod && _workspace.canCreate(AppModule.trees);
    final canUpdate = _workspace.canUpdate(AppModule.trees);
    final canDelete = _workspace.canDelete(AppModule.trees);
    final totalTons = _treeProvider.totalAnnualOffsetTons;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(
          onAdd: canCreate ? () => _openFormSheet() : null,
          onRefresh: _treeProvider.isLoading ? null : _treeProvider.load,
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
          label: 'Saved Tree Sinks (${items.length})',
          value: '-${totalTons.toStringAsFixed(3)} tCO₂e / yr',
          color: _kTreeGreen,
        ),
        const SizedBox(height: 16),
        if (_treeProvider.isLoading && items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_treeProvider.errorMessage != null && items.isEmpty)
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
                  _treeProvider.errorMessage!,
                  style: const TextStyle(
                    color: Color(0xFF991B1B),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _treeProvider.load,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Retry'),
                ),
              ],
            ),
          )
        else if (items.isEmpty)
          LedgerEmptyState(
            icon: Icons.park_outlined,
            message:
                'No tree groves saved for ${_workspace.activePeriod?.name ?? 'this period'}.',
            onAdd: canCreate ? () => _openFormSheet() : () {},
            buttonLabel: canCreate ? 'Add Native Tree Grove' : 'No Entries Yet',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, _) => const LedgerCardDivider(),
            itemBuilder: (context, index) {
              final item = items[index];
              return _PersistedTreeCard(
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
              label: 'Add Another Tree Grove',
              color: _kTreeGreen,
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildGuestPreviewLedger() {
    final totalTons = _engine.totalTreeOffsetTons;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(onAdd: _addLegacyGuestRow),
        const SizedBox(height: 14),
        LedgerSummaryPill(
          label: 'Total Tree Sinks',
          value: '-${totalTons.toStringAsFixed(2)} tCO₂e / yr',
          color: _kTreeGreen,
        ),
        const SizedBox(height: 16),
        if (_engine.treeRows.isEmpty)
          LedgerEmptyState(
            icon: Icons.park_outlined,
            message: 'No tree groves recorded yet.',
            onAdd: _addLegacyGuestRow,
            buttonLabel: 'Add Native Tree Grove',
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _engine.treeRows.length,
            separatorBuilder: (_, _) => const LedgerCardDivider(),
            itemBuilder: (context, index) {
              final row = _engine.treeRows[index];
              return _LegacyTreeCard(
                row: row,
                index: index + 1,
                onDelete: () => _engine.removeTree(row.id),
                onChanged: () => _engine.refresh(),
              );
            },
          ),
          const SizedBox(height: 16),
          LedgerAddMoreButton(
            onPressed: _addLegacyGuestRow,
            label: 'Add Another Tree Grove',
            color: _kTreeGreen,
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
                  backgroundColor: _kTreeGreen,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: Text(
                  'Add Grove',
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
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.park_rounded,
                    color: _kTreeGreen,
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
                        'Native Tree Carbon Sinks',
                        style: AppTypography.titleMedium.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Botanical Sequestration (16 native species)',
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

class _PersistedTreeCard extends StatelessWidget {
  final TreeActivity item;
  final int index;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _PersistedTreeCard({
    required this.item,
    required this.index,
    this.onEdit,
    this.onDelete,
  });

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
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                item.categoryLabel,
                style: GoogleFonts.inter(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: _kTreeGreen,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Grove #$index',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: AppColors.dark,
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
          item.displaySpecies,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          '${item.treeCount} trees · ${item.absorptionRateKg.toStringAsFixed(1)} kg CO₂/tree/yr',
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
              '${item.treeCount} trees × ${item.absorptionRateKg.toStringAsFixed(1)} kg/yr',
          result: '-${item.annualOffsetTons.toStringAsFixed(3)} tCO₂e/yr',
          color: _kTreeGreen,
        ),
      ],
    );
  }
}

class _TreeActivityFormSheet extends StatefulWidget {
  final TreeActivity? existing;
  final TreeProvider treeProvider;

  const _TreeActivityFormSheet({
    this.existing,
    required this.treeProvider,
  });

  @override
  State<_TreeActivityFormSheet> createState() => _TreeActivityFormSheetState();
}

class _TreeActivityFormSheetState extends State<_TreeActivityFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late String _speciesKey;
  late TextEditingController _customNameCtrl;
  late TextEditingController _customRateCtrl;
  late TextEditingController _countCtrl;
  late TextEditingController _notesCtrl;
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
    final nativeList = EmissionFactors.nativeTrees.keys.toList();
    if (e == null) {
      _speciesKey = 'neem';
      _customNameCtrl = TextEditingController();
      _customRateCtrl = TextEditingController(text: '25.0');
      _countCtrl = TextEditingController(text: '50');
      _notesCtrl = TextEditingController();
    } else if (nativeList.contains(e.speciesKey)) {
      _speciesKey = e.speciesKey;
      _customNameCtrl = TextEditingController();
      _customRateCtrl = TextEditingController(text: '25.0');
      _countCtrl = TextEditingController(text: '${e.treeCount}');
      _notesCtrl = TextEditingController(text: e.notes);
    } else {
      _speciesKey = 'other';
      _customNameCtrl = TextEditingController(
        text: e.customSpeciesName.isNotEmpty
            ? e.customSpeciesName
            : TreeActivity.titleForSpeciesKey(e.speciesKey),
      );
      _customRateCtrl = TextEditingController(
        text: '${e.absorptionRateKg}',
      );
      _countCtrl = TextEditingController(text: '${e.treeCount}');
      _notesCtrl = TextEditingController(text: e.notes);
    }
  }

  @override
  void dispose() {
    _customNameCtrl.dispose();
    _customRateCtrl.dispose();
    _countCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final isOther = _speciesKey == 'other';
    final input = TreeActivityInput(
      speciesKey: _speciesKey,
      customSpeciesName: isOther ? _customNameCtrl.text.trim() : '',
      treeCount: int.parse(_countCtrl.text.trim()),
      customAbsorptionRateKg:
          isOther ? double.parse(_customRateCtrl.text.trim()) : null,
      notes: _notesCtrl.text.trim(),
    );

    final res = widget.existing == null
        ? await widget.treeProvider.createTree(input)
        : await widget.treeProvider.updateTree(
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
    final nativeList = EmissionFactors.nativeTrees.keys.toList();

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
                    isEdit ? 'Edit Tree Grove' : 'Add Tree Grove',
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
                    value: _speciesKey,
                    style: _fieldStyle,
                    decoration: buildLedgerInputDeco('Tree Species'),
                    items: [
                      ...nativeList.map((key) {
                        final rate = EmissionFactors.nativeTrees[key]!;
                        final title = TreeActivity.titleForSpeciesKey(key);
                        return DropdownMenuItem(
                          value: key,
                          child: Text('$title ($rate kg/yr)'),
                        );
                      }),
                      const DropdownMenuItem(
                        value: 'other',
                        child: Text('Other / Custom Species'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _speciesKey = val);
                    },
                  ),
                  if (_speciesKey == 'other') ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _customNameCtrl,
                            style: _fieldStyle,
                            decoration:
                                buildLedgerInputDeco('Custom Species Name *'),
                            validator: (v) {
                              if (_speciesKey == 'other' &&
                                  (v == null || v.trim().isEmpty)) {
                                return 'Species name required';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _customRateCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: _fieldStyle,
                            decoration:
                                buildLedgerInputDeco('Absorption (kg/yr) *'),
                            validator: (v) => _speciesKey == 'other'
                                ? ActivityValidators.validateNonNegativeDouble(
                                    v,
                                    min: 0.1,
                                    label: 'Absorption rate',
                                  )
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _countCtrl,
                    keyboardType: TextInputType.number,
                    style: _fieldStyle,
                    decoration:
                        buildLedgerInputDeco('Number of Mature Trees *'),
                    validator: (v) => ActivityValidators.validateNonNegativeInt(
                      v,
                      label: 'Tree count',
                    ),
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
                backgroundColor: _kTreeGreen,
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
                      isEdit ? 'Save Changes' : 'Save Tree Grove',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegacyTreeCard extends StatelessWidget {
  final TreeOffsetRow row;
  final int index;
  final VoidCallback onDelete;
  final VoidCallback onChanged;

  const _LegacyTreeCard({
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
    final nativeList = EmissionFactors.nativeTrees.keys.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Bio Sink',
                style: GoogleFonts.inter(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: _kTreeGreen,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Grove #$index',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: AppColors.dark,
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: onDelete,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  size: 16,
                  color: Color(0xFFDC2626),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: nativeList.contains(row.speciesKey) ? row.speciesKey : 'other',
          style: _fieldStyle,
          decoration: buildLedgerInputDeco('Tree Species'),
          items: [
            ...nativeList.map((key) {
              final rate = EmissionFactors.nativeTrees[key]!;
              final title = TreeActivity.titleForSpeciesKey(key);
              return DropdownMenuItem(
                value: key,
                child: Text('$title ($rate kg/yr)', style: _fieldStyle),
              );
            }),
            const DropdownMenuItem(
              value: 'other',
              child: Text('Other / Custom Species', style: _fieldStyle),
            ),
          ],
          onChanged: (val) {
            if (val != null) {
              row.speciesKey = val;
              onChanged();
            }
          },
        ),
        const SizedBox(height: 10),
        if (row.speciesKey == 'other') ...[
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: row.customSpeciesName,
                  style: _fieldStyle,
                  decoration: buildLedgerInputDeco('Custom Species Name'),
                  onChanged: (val) {
                    row.customSpeciesName = val;
                    onChanged();
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  initialValue: row.customAbsorptionRate.toString(),
                  keyboardType: TextInputType.number,
                  style: _fieldStyle,
                  decoration: buildLedgerInputDeco('Absorption (kg/yr)'),
                  onChanged: (val) {
                    row.customAbsorptionRate = double.tryParse(val) ?? 25.0;
                    onChanged();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        TextFormField(
          initialValue: row.treeCount.toString(),
          keyboardType: TextInputType.number,
          style: _fieldStyle,
          decoration: buildLedgerInputDeco('Number of Mature Trees'),
          onChanged: (val) {
            row.treeCount = int.tryParse(val) ?? 0;
            onChanged();
          },
        ),
        const SizedBox(height: 10),
        LedgerCalcBadge(
          formula:
              '${row.treeCount} trees × ${row.absorptionRate.toStringAsFixed(1)} kg/yr',
          result: '-${row.annualOffsetTons.toStringAsFixed(3)} tCO₂e/yr',
          color: _kTreeGreen,
        ),
      ],
    );
  }
}
