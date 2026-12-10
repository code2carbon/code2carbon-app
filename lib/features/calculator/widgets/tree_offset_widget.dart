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
import '../models/tree_activity_model.dart';
import '../providers/tree_provider.dart';
import '../services/activity_validators.dart';
import '../services/calculator_engine.dart';
import 'ledger_shared_widgets.dart';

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
    await AppBottomSheet.show<void>(
      context,
      builder: (_) => _TreeActivityFormSheet(
        existing: existing,
        treeProvider: _treeProvider,
      ),
    );
  }

  Future<void> _confirmDelete(TreeActivity item) async {
    final confirmed = await AppConfirmDialog.show(
      context,
      title: 'Delete Tree Grove?',
      message:
          'Delete "${item.displaySpecies}" (${item.treeCount} trees) from the active reporting period?',
      confirmLabel: 'Delete',
      destructive: true,
    );

    if (!confirmed || !mounted) return;
    final res = await _treeProvider.deleteTree(item.id);
    if (!mounted) return;
    if (res.success) {
      AppSnackBar.success(context, res.message ?? 'Tree grove deleted.');
    } else {
      AppSnackBar.error(context, res.message ?? 'Failed to delete record.');
    }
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
        LedgerHeader(
          icon: Icons.park_rounded,
          title: 'Native Tree Carbon Sinks',
          subtitle: 'Botanical Sequestration (16 native species)',
          accentColor: AppColors.offset,
          accentBackground: AppColors.offsetLight,
          addLabel: 'Add Grove',
          onAdd: canCreate ? () => _openFormSheet() : null,
          onRefresh: _treeProvider.isLoading ? null : _treeProvider.load,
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
          label: 'Saved Tree Sinks (${items.length})',
          value: '-${totalTons.toStringAsFixed(3)} tCO₂e / yr',
          color: AppColors.offset,
        ),
        const SizedBox(height: AppSpacing.md),

        if (_treeProvider.isLoading && items.isEmpty)
          const AppStateView.loading(title: 'Loading tree groves...')
        else if (_treeProvider.errorMessage != null && items.isEmpty)
          LedgerNoticeBanner(
            message: _treeProvider.errorMessage!,
            isError: true,
            onRetry: _treeProvider.load,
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
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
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
            const SizedBox(height: AppSpacing.md),
            LedgerAddMoreButton(
              onPressed: () => _openFormSheet(),
              label: 'Add Another Tree Grove',
              color: AppColors.primary,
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
        LedgerHeader(
          icon: Icons.park_rounded,
          title: 'Native Tree Carbon Sinks',
          subtitle: 'Botanical Sequestration (16 native species)',
          accentColor: AppColors.offset,
          accentBackground: AppColors.offsetLight,
          addLabel: 'Add Grove',
          onAdd: _addLegacyGuestRow,
        ),
        const SizedBox(height: AppSpacing.md),
        LedgerSummaryPill(
          label: 'Total Tree Sinks',
          value: '-${totalTons.toStringAsFixed(2)} tCO₂e / yr',
          color: AppColors.offset,
        ),
        const SizedBox(height: AppSpacing.md),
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
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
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
          const SizedBox(height: AppSpacing.md),
          LedgerAddMoreButton(
            onPressed: _addLegacyGuestRow,
            label: 'Add Another Tree Grove',
            color: AppColors.primary,
          ),
        ],
      ],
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
    final countFormatted = NumberFormat('#,##0').format(item.treeCount);

    return LedgerRecordCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LedgerRecordHeaderRow(
            badges: [
              AppBadge(
                label: 'Grove #$index · ${item.categoryLabel}',
                tone: AppBadgeTone.success,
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
                      item.displaySpecies,
                      style: AppTypography.titleMedium.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$countFormatted trees · ${item.absorptionRateKg.toStringAsFixed(1)} kg CO₂/tree/yr',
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
                    '-${item.annualOffsetTons.toStringAsFixed(3)}',
                    style: AppTypography.displaySmall.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.offset,
                    ),
                  ),
                  Text(
                    'tCO₂e/yr',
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
            'Calc: $countFormatted trees × ${item.absorptionRateKg.toStringAsFixed(1)} kg CO₂/yr absorbed',
            style: AppTypography.meta.copyWith(color: AppColors.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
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
    AppSnackBar.success(context, res.message ?? 'Tree grove saved.');
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final nativeList = EmissionFactors.nativeTrees.keys.toList();

    return AppBottomSheet(
      title: isEdit ? 'Edit Tree Grove' : 'Add Tree Grove',
      subtitle: 'Log mature campus trees for annual botanical carbon sequestration',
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
              label: 'Tree Species',
              value: _speciesKey,
              requiredField: true,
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
              const SizedBox(height: AppSpacing.sm),
              _TreeResponsivePair(
                first: AppTextField(
                  controller: _customNameCtrl,
                  label: 'Custom Species Name',
                  hintText: 'e.g. Silver Oak',
                  requiredField: true,
                  textInputAction: TextInputAction.next,
                  validator: (v) {
                    if (_speciesKey == 'other' &&
                        (v == null || v.trim().isEmpty)) {
                      return 'Species name required';
                    }
                    return null;
                  },
                ),
                second: AppTextField(
                  controller: _customRateCtrl,
                  label: 'Absorption (kg/yr)',
                  hintText: 'e.g. 25',
                  requiredField: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.next,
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
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _countCtrl,
              label: 'Number of Mature Trees',
              hintText: 'e.g. 50',
              requiredField: true,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              validator: (v) => ActivityValidators.validateNonNegativeInt(
                v,
                label: 'Tree count',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _notesCtrl,
              label: 'Notes (Optional)',
              hintText: 'Campus garden block or plantation drive note',
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (!_isSaving) _save();
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton.primary(
              label: isEdit ? 'Save Changes' : 'Save Tree Grove',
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

class _LegacyTreeCard extends StatefulWidget {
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

  @override
  State<_LegacyTreeCard> createState() => _LegacyTreeCardState();
}

class _LegacyTreeCardState extends State<_LegacyTreeCard> {
  @override
  Widget build(BuildContext context) {
    final nativeList = EmissionFactors.nativeTrees.keys.toList();
    final selectedKey =
        nativeList.contains(widget.row.speciesKey) ? widget.row.speciesKey : 'other';

    return LedgerRecordCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LedgerRecordHeaderRow(
            badges: [
              AppBadge(
                label: 'Grove #${widget.index} · Bio Sink',
                tone: AppBadgeTone.success,
              ),
            ],
            onDelete: widget.onDelete,
          ),
          AppDropdownField<String>(
            label: 'Tree Species',
            value: selectedKey,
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
              if (val != null) {
                setState(() => widget.row.speciesKey = val);
                widget.onChanged();
              }
            },
          ),
          if (selectedKey == 'other') ...[
            const SizedBox(height: AppSpacing.sm),
            _TreeResponsivePair(
              first: TextFormField(
                initialValue: widget.row.customSpeciesName,
                style: AppTypography.inputField,
                decoration:
                    const InputDecoration(labelText: 'Custom Species Name'),
                onChanged: (val) {
                  widget.row.customSpeciesName = val;
                  widget.onChanged();
                },
              ),
              second: TextFormField(
                initialValue: widget.row.customAbsorptionRate.toString(),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: AppTypography.inputField,
                decoration:
                    const InputDecoration(labelText: 'Absorption (kg/yr)'),
                onChanged: (val) {
                  widget.row.customAbsorptionRate = double.tryParse(val) ?? 25.0;
                  widget.onChanged();
                },
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          TextFormField(
            initialValue: widget.row.treeCount.toString(),
            keyboardType: TextInputType.number,
            style: AppTypography.inputField,
            decoration:
                const InputDecoration(labelText: 'Number of Mature Trees'),
            onChanged: (val) {
              final parsed = int.tryParse(val) ?? 0;
              widget.row.treeCount = parsed < 0 ? 0 : parsed;
              widget.onChanged();
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          LedgerCalcBadge(
            formula:
                '${widget.row.treeCount} trees × ${widget.row.absorptionRate.toStringAsFixed(1)} kg/yr',
            result: '-${widget.row.annualOffsetTons.toStringAsFixed(3)} tCO₂e/yr',
            color: AppColors.offset,
          ),
        ],
      ),
    );
  }
}

class _TreeResponsivePair extends StatelessWidget {
  final Widget first;
  final Widget second;

  const _TreeResponsivePair({required this.first, required this.second});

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
