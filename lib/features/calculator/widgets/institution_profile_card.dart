import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../../attachments/models/attachment_model.dart';
import '../../attachments/providers/attachment_provider.dart';
import '../../institutions/models/institution_model.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../../institutions/services/institution_service.dart';
import '../../institutions/widgets/workspace_switcher_sheet.dart';
import '../../members/models/member_models.dart';
import '../providers/calculation_snapshot_provider.dart';
import '../services/calculator_engine.dart';

class InstitutionProfileCard extends StatefulWidget {
  const InstitutionProfileCard({super.key});

  @override
  State<InstitutionProfileCard> createState() => _InstitutionProfileCardState();
}

class _InstitutionProfileCardState extends State<InstitutionProfileCard> {
  final _engine = CalculatorEngine();
  final _workspace = WorkspaceProvider();
  final _attachmentProvider = AttachmentProvider();

  bool _isEditingCloud = false;
  bool _isSavingCloud = false;
  String? _seededInstitutionId;
  String _selectedType = 'university';
  final Map<String, Uint8List> _previewBytesByKind = {};
  final Map<String, String> _signedUrlByAttachmentId = {};
  final Set<String> _fetchingSignedUrlIds = {};

  late TextEditingController _nameController;
  late TextEditingController _addressController;
  late TextEditingController _cityController;
  late TextEditingController _stateController;
  late TextEditingController _countryController;
  late TextEditingController _pincodeController;
  late TextEditingController _contactController;
  late TextEditingController _emailController;
  late TextEditingController _websiteController;
  late TextEditingController _campusAreaController;
  late TextEditingController _builtUpAreaController;
  late TextEditingController _populationController;
  late TextEditingController _studentsController;
  late TextEditingController _facultyController;
  late TextEditingController _latController;
  late TextEditingController _lngController;

  @override
  void initState() {
    super.initState();
    _initControllers();
    _syncControllersFromSource();
    _workspace.addListener(_onWorkspaceChanged);
  }

  void _initControllers() {
    _nameController = TextEditingController();
    _addressController = TextEditingController();
    _cityController = TextEditingController();
    _stateController = TextEditingController();
    _countryController = TextEditingController();
    _pincodeController = TextEditingController();
    _contactController = TextEditingController();
    _emailController = TextEditingController();
    _websiteController = TextEditingController();
    _campusAreaController = TextEditingController();
    _builtUpAreaController = TextEditingController();
    _populationController = TextEditingController();
    _studentsController = TextEditingController();
    _facultyController = TextEditingController();
    _latController = TextEditingController();
    _lngController = TextEditingController();
  }

  void _onWorkspaceChanged() {
    if (!mounted) return;
    if (!_isEditingCloud) {
      _syncControllersFromSource();
    }
  }

  void _syncControllersFromSource() {
    final activeInst = _workspace.activeInstitution;
    if (_workspace.hasActiveWorkspace && activeInst != null) {
      _seededInstitutionId = activeInst.id;
      _selectedType = activeInst.institutionType;
      _nameController.text = activeInst.name;
      _addressController.text = activeInst.address;
      _cityController.text = activeInst.city;
      _stateController.text = activeInst.state;
      _countryController.text = activeInst.country;
      _pincodeController.text = activeInst.pincode;
      _contactController.text = activeInst.contactPhone;
      _emailController.text = activeInst.contactEmail;
      _websiteController.text = activeInst.website ?? '';
      _campusAreaController.text =
          activeInst.campusArea != null ? activeInst.campusArea.toString() : '';
      _builtUpAreaController.text = activeInst.builtUpArea != null
          ? activeInst.builtUpArea.toString()
          : '';
      _populationController.text = activeInst.totalPopulation != null
          ? activeInst.totalPopulation.toString()
          : '';
      _studentsController.text = activeInst.studentCount != null
          ? activeInst.studentCount.toString()
          : '';
      _facultyController.text = activeInst.facultyCount != null
          ? activeInst.facultyCount.toString()
          : '';
      return;
    }

    _seededInstitutionId = null;
    final p = _engine.profile;
    _nameController.text = p.name;
    _addressController.text = p.address;
    _contactController.text = p.contact;
    _emailController.text = p.email;
    _campusAreaController.text = p.campusAreaAcres.toString();
    _builtUpAreaController.text = p.builtUpAreaSqm.toString();
    _populationController.text = p.totalPopulation.toString();
    _studentsController.text = p.studentsCount.toString();
    _latController.text = p.latitude.toString();
    _lngController.text = p.longitude.toString();
  }

  @override
  void dispose() {
    _workspace.removeListener(_onWorkspaceChanged);
    _nameController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _countryController.dispose();
    _pincodeController.dispose();
    _contactController.dispose();
    _emailController.dispose();
    _websiteController.dispose();
    _campusAreaController.dispose();
    _builtUpAreaController.dispose();
    _populationController.dispose();
    _studentsController.dispose();
    _facultyController.dispose();
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  void _saveGuestProfile() {
    if (_workspace.hasActiveWorkspace) return;
    final updated = _engine.profile.copyWith(
      name: _nameController.text.trim(),
      address: _addressController.text.trim(),
      contact: _contactController.text.trim(),
      email: _emailController.text.trim(),
      campusAreaAcres: double.tryParse(_campusAreaController.text) ?? 45.0,
      builtUpAreaSqm: double.tryParse(_builtUpAreaController.text) ?? 28900.0,
      totalPopulation: int.tryParse(_populationController.text) ?? 3500,
      studentsCount: int.tryParse(_studentsController.text) ?? 3000,
      latitude: double.tryParse(_latController.text) ?? 18.5204,
      longitude: double.tryParse(_lngController.text) ?? 73.8567,
    );
    _engine.updateProfile(updated);
  }

  Future<void> _saveCloudProfile() async {
    FocusScope.of(context).unfocus();
    final activeInst = _workspace.activeInstitution;
    if (activeInst == null) return;

    final students = int.tryParse(_studentsController.text.trim());
    final faculty = int.tryParse(_facultyController.text.trim());
    final explicitPop = int.tryParse(_populationController.text.trim());
    final totalPop = explicitPop ??
        ((students != null || faculty != null)
            ? (students ?? 0) + (faculty ?? 0)
            : activeInst.totalPopulation);

    final updated = Institution(
      id: activeInst.id,
      name: _nameController.text.trim(),
      institutionType: _selectedType,
      address: _addressController.text.trim(),
      city: _cityController.text.trim(),
      state: _stateController.text.trim(),
      country: _countryController.text.trim().isEmpty
          ? 'India'
          : _countryController.text.trim(),
      pincode: _pincodeController.text.trim(),
      contactEmail: _emailController.text.trim(),
      contactPhone: _contactController.text.trim(),
      website: _websiteController.text.trim().isEmpty
          ? null
          : _websiteController.text.trim(),
      campusArea: double.tryParse(_campusAreaController.text.trim()),
      builtUpArea: double.tryParse(_builtUpAreaController.text.trim()),
      studentCount: students,
      facultyCount: faculty,
      totalPopulation: totalPop,
      createdBy: activeInst.createdBy,
      createdAt: activeInst.createdAt,
    );

    setState(() => _isSavingCloud = true);
    final res = await _workspace.updateActiveInstitution(updated);
    if (res.success) {
      await CalculationSnapshotProvider().recomputeAndSaveSnapshot(_workspace);
    }
    if (!mounted) return;
    setState(() {
      _isSavingCloud = false;
      if (res.success) {
        _isEditingCloud = false;
      }
    });

    final msg = res.message ?? 'Updated.';
    if (res.success) {
      AppSnackBar.success(context, msg);
    } else {
      AppSnackBar.error(context, msg);
    }
  }

  void _openWorkspaceSwitcher() {
    AppBottomSheet.show<void>(
      context,
      builder: (_) => const WorkspaceSwitcherSheet(),
    );
  }

  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() => _previewBytesByKind[AttachmentKind.logo] = bytes);
    if (_workspace.hasActiveWorkspace) {
      await _uploadInstitutionAsset(
        attachmentKind: AttachmentKind.logo,
        fileName: picked.name,
        bytes: bytes,
      );
      return;
    }
    setState(() {
      _engine.profile.logoPath = picked.path;
      _engine.profile.logoFileName = picked.name;
    });
    _engine.refresh();
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() => _previewBytesByKind[AttachmentKind.campusPhoto] = bytes);
    if (_workspace.hasActiveWorkspace) {
      await _uploadInstitutionAsset(
        attachmentKind: AttachmentKind.campusPhoto,
        fileName: picked.name,
        bytes: bytes,
      );
      return;
    }
    setState(() {
      _engine.profile.collegePhotoPath = picked.path;
      _engine.profile.photoFileName = picked.name;
    });
    _engine.refresh();
  }

  Future<void> _pickLayoutPlan() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: InstitutionAttachment.allowedExtensions,
    );
    if (result.isEmpty) return;
    final file = result.first;
    final bytes = await file.readAsBytes();
    final ext = InstitutionAttachment.extensionOf(file.name);
    final isImg = ext == 'png' || ext == 'jpg' || ext == 'jpeg' || ext == 'webp';
    if (!mounted) return;
    if (isImg) {
      setState(() => _previewBytesByKind[AttachmentKind.layoutPlan] = bytes);
    }
    if (_workspace.hasActiveWorkspace) {
      await _uploadInstitutionAsset(
        attachmentKind: AttachmentKind.layoutPlan,
        fileName: file.name,
        bytes: bytes,
      );
      return;
    }
    setState(() {
      _engine.profile.layoutPlanPath = file.path;
      _engine.profile.layoutFileName = file.name;
    });
    _engine.refresh();
  }

  void _ensureSignedUrlCached(InstitutionAttachment? asset) {
    if (asset == null ||
        !asset.isImage ||
        _signedUrlByAttachmentId.containsKey(asset.id) ||
        _fetchingSignedUrlIds.contains(asset.id)) {
      return;
    }
    _fetchingSignedUrlIds.add(asset.id);
    _attachmentProvider.getSignedUrl(asset).then((res) {
      _fetchingSignedUrlIds.remove(asset.id);
      if (!mounted) return;
      if (res.success && res.url != null) {
        setState(() => _signedUrlByAttachmentId[asset.id] = res.url!);
      }
    });
  }

  Future<void> _uploadInstitutionAsset({
    required String attachmentKind,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final instId = _workspace.activeInstitutionId;
    if (instId == null) return;
    final res = await _attachmentProvider.uploadBytes(
      bucketId: AttachmentBuckets.institutionAssets,
      attachmentKind: attachmentKind,
      module: AppModule.attachments,
      reportingPeriodId: _workspace.activePeriodId,
      relatedTable: 'institutions',
      relatedRecordId: instId,
      fileName: fileName,
      bytes: bytes,
    );
    if (!mounted) return;
    final msg = res.message ?? 'Done';
    if (res.success) {
      AppSnackBar.success(context, msg);
    } else {
      AppSnackBar.error(context, msg);
    }
  }

  Future<void> _openCloudAsset(InstitutionAttachment asset) async {
    final res = await _attachmentProvider.getSignedUrl(asset);
    if (!mounted) return;
    if (!res.success || res.url == null) {
      AppSnackBar.error(context, res.message ?? 'Unable to open file.');
      return;
    }
    await launchUrl(
      Uri.parse(res.url!),
      mode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
    );
  }

  Future<void> _removeCloudAsset(InstitutionAttachment asset) async {
    final res = await _attachmentProvider.deleteAttachment(asset);
    if (!mounted) return;
    if (res.success) {
      setState(() {
        _previewBytesByKind.remove(asset.attachmentKind);
        _signedUrlByAttachmentId.remove(asset.id);
      });
    }
    final msg = res.message ?? 'Removed.';
    if (res.success) {
      AppSnackBar.success(context, msg);
    } else {
      AppSnackBar.error(context, msg);
    }
  }

  Widget _buildResponsivePair(Widget left, Widget right) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 310) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              left,
              const SizedBox(height: AppSpacing.sm),
              right,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: left),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: right),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_workspace, _attachmentProvider]),
      builder: (context, _) {
        final activeInst = _workspace.activeInstitution;
        final isCloud = _workspace.hasActiveWorkspace && activeInst != null;

        if (isCloud &&
            !_isEditingCloud &&
            _seededInstitutionId != activeInst.id) {
          _syncControllersFromSource();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: const Icon(
                    Icons.apartment_rounded,
                    color: AppColors.primaryDark,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'INSTITUTIONAL PROFILE',
                        style: AppTypography.sectionBadge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isCloud ? activeInst.name : 'Campus & Spatial Baseline',
                        style: AppTypography.displaySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              isCloud
                  ? 'Synced from your selected institution workspace (${_workspace.activePeriod?.name ?? 'No period'}).'
                  : 'Guest Preview Mode • Sign in to load your institution workspace.',
              style: AppTypography.bodySmall,
            ),
            const Divider(
              height: AppSpacing.xl,
              color: AppColors.borderDivider,
            ),

            if (isCloud)
              _buildCloudInstitutionSection(activeInst)
            else
              _buildGuestFormSection(),

            const Divider(
              height: AppSpacing.xl + 4,
              color: AppColors.borderDivider,
            ),
            const _SectionLabel(
              title: 'Institutional Assets & Branding',
              icon: Icons.attach_file_rounded,
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Uploaded College Logo appears automatically on generated PDF audit reports.',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            _buildAttachmentRow(isCloud),
            const SizedBox(height: AppSpacing.md),
          ],
        );
      },
    );
  }

  Widget _buildCloudInstitutionSection(Institution inst) {
    final canEdit = _workspace.activeMembership?.isAdminOrOwner ?? false;
    final fullAddress = [
      inst.address,
      inst.city,
      inst.state,
      inst.pincode,
      inst.country,
    ].map((e) => e.trim()).where((e) => e.isNotEmpty).join(', ');

    if (!_isEditingCloud) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppBadge(
                label: InstitutionService.displayTypeLabel(
                  inst.institutionType,
                ),
                tone: AppBadgeTone.primary,
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppButton.outlined(
                    label: 'Change',
                    icon: Icons.swap_horiz_rounded,
                    onPressed: _openWorkspaceSwitcher,
                  ),
                  if (canEdit) ...[
                    const SizedBox(width: AppSpacing.xs),
                    AppButton(
                      label: 'Edit',
                      icon: Icons.edit_outlined,
                      onPressed: () {
                        _syncControllersFromSource();
                        setState(() => _isEditingCloud = true);
                      },
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _InfoRow(
            icon: Icons.location_on_outlined,
            label: 'Location',
            value: fullAddress.isNotEmpty ? fullAddress : 'Address not added',
          ),
          _InfoRow(
            icon: Icons.email_outlined,
            label: 'Contact Email',
            value: inst.contactEmail.isNotEmpty
                ? inst.contactEmail
                : 'Not specified',
          ),
          _InfoRow(
            icon: Icons.phone_outlined,
            label: 'Contact Phone',
            value: inst.contactPhone.isNotEmpty
                ? inst.contactPhone
                : 'Not specified',
          ),
          if (inst.website != null && inst.website!.trim().isNotEmpty)
            _InfoRow(
              icon: Icons.language_outlined,
              label: 'Website',
              value: inst.website!,
            ),
          const SizedBox(height: AppSpacing.sm),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _StatPill(
                    label: 'Students',
                    value: '${inst.studentCount ?? 0}',
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _StatPill(
                    label: 'Faculty / Staff',
                    value: '${inst.facultyCount ?? 0}',
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _StatPill(
                    label: 'Population',
                    value: '${inst.totalPopulation ?? 0}',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _StatPill(
                    label: 'Campus Area',
                    value: '${(inst.campusArea ?? 0).toStringAsFixed(1)} acres',
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _StatPill(
                    label: 'Built-Up Area',
                    value: '${(inst.builtUpArea ?? 0).toStringAsFixed(0)} m²',
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    // Open-canvas Cloud Edit Mode (uses AppTheme readable floating labels)
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Edit Institution Profile', style: AppTypography.titleMedium),
            AppButton.text(
              label: 'Cancel',
              onPressed: _isSavingCloud
                  ? null
                  : () {
                      _syncControllersFromSource();
                      setState(() => _isEditingCloud = false);
                    },
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        AppTextField(
          controller: _nameController,
          label: 'Institution Name',
          prefixIcon: Icons.school_outlined,
          requiredField: true,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppDropdownField<String>(
          label: 'Institution Type',
          prefixIcon: Icons.category_outlined,
          value: InstitutionService.institutionTypes
                  .any((t) => t.value == _selectedType)
              ? _selectedType
              : 'educational',
          items: InstitutionService.institutionTypes
              .map(
                (t) => DropdownMenuItem<String>(
                  value: t.value,
                  child: Text(t.label),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => _selectedType = v);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        AppTextField(
          controller: _addressController,
          label: 'Address',
          prefixIcon: Icons.location_on_outlined,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: AppSpacing.sm),
        _buildResponsivePair(
          AppTextField(
            controller: _cityController,
            label: 'City',
            prefixIcon: Icons.location_city_outlined,
            textInputAction: TextInputAction.next,
          ),
          AppTextField(
            controller: _stateController,
            label: 'State',
            prefixIcon: Icons.map_outlined,
            textInputAction: TextInputAction.next,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _buildResponsivePair(
          AppTextField(
            controller: _pincodeController,
            label: 'Pincode',
            prefixIcon: Icons.pin_drop_outlined,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
          ),
          AppTextField(
            controller: _countryController,
            label: 'Country',
            prefixIcon: Icons.public_outlined,
            textInputAction: TextInputAction.next,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppTextField(
          controller: _emailController,
          label: 'Contact Email',
          prefixIcon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: AppSpacing.sm),
        _buildResponsivePair(
          AppTextField(
            controller: _contactController,
            label: 'Contact Phone',
            prefixIcon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
          ),
          AppTextField(
            controller: _websiteController,
            label: 'Website',
            prefixIcon: Icons.language_outlined,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.next,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _buildResponsivePair(
          AppTextField(
            controller: _campusAreaController,
            label: 'Campus (acres)',
            prefixIcon: Icons.landscape_outlined,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.next,
          ),
          AppTextField(
            controller: _builtUpAreaController,
            label: 'Built-up (m²)',
            prefixIcon: Icons.square_foot_outlined,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.next,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _buildResponsivePair(
          AppTextField(
            controller: _studentsController,
            label: 'Students',
            prefixIcon: Icons.person_outline,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
          ),
          AppTextField(
            controller: _facultyController,
            label: 'Faculty / Staff',
            prefixIcon: Icons.badge_outlined,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppTextField(
          controller: _populationController,
          label: 'Total Population',
          prefixIcon: Icons.groups_outlined,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton.primary(
          label: _isSavingCloud ? 'Saving Profile...' : 'Save Changes to Cloud',
          icon: Icons.save_outlined,
          isLoading: _isSavingCloud,
          onPressed: _saveCloudProfile,
        ),
      ],
    );
  }

  Widget _buildGuestFormSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionLabel(
          title: 'Identity & Contact',
          icon: Icons.badge_outlined,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppTextField(
          controller: _nameController,
          label: 'Institution Name',
          prefixIcon: Icons.school_outlined,
          textInputAction: TextInputAction.next,
          onChanged: (_) => _saveGuestProfile(),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppTextField(
          controller: _addressController,
          label: 'Campus Address',
          prefixIcon: Icons.location_on_outlined,
          textInputAction: TextInputAction.next,
          onChanged: (_) => _saveGuestProfile(),
        ),
        const SizedBox(height: AppSpacing.sm),
        _buildResponsivePair(
          AppTextField(
            controller: _contactController,
            label: 'Contact (+91)',
            prefixIcon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            onChanged: (_) => _saveGuestProfile(),
          ),
          AppTextField(
            controller: _emailController,
            label: 'Official Email',
            prefixIcon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            onChanged: (_) => _saveGuestProfile(),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const _SectionLabel(
          title: 'Demographics & Campus Area',
          icon: Icons.groups_outlined,
        ),
        const SizedBox(height: AppSpacing.sm),
        _buildResponsivePair(
          AppTextField(
            controller: _campusAreaController,
            label: 'Campus Area (acres)',
            prefixIcon: Icons.landscape_outlined,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.next,
            onChanged: (_) => _saveGuestProfile(),
          ),
          AppTextField(
            controller: _builtUpAreaController,
            label: 'Built-up Area (m²)',
            prefixIcon: Icons.square_foot_outlined,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.next,
            onChanged: (_) => _saveGuestProfile(),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _buildResponsivePair(
          AppTextField(
            controller: _populationController,
            label: 'Total Population',
            prefixIcon: Icons.groups_outlined,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            onChanged: (_) => _saveGuestProfile(),
          ),
          AppTextField(
            controller: _studentsController,
            label: 'Students Count',
            prefixIcon: Icons.person_outline,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            onChanged: (_) => _saveGuestProfile(),
          ),
        ),
      ],
    );
  }

  Widget _buildAttachmentRow(bool isCloud) {
    final logoAsset = isCloud
        ? _attachmentProvider.latestAssetForKind(AttachmentKind.logo)
        : null;
    final photoAsset = isCloud
        ? _attachmentProvider.latestAssetForKind(AttachmentKind.campusPhoto)
        : null;
    final layoutAsset = isCloud
        ? _attachmentProvider.latestAssetForKind(AttachmentKind.layoutPlan)
        : null;

    if (isCloud) {
      _ensureSignedUrlCached(logoAsset);
      _ensureSignedUrlCached(photoAsset);
      _ensureSignedUrlCached(layoutAsset);
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _FileUploadTile(
              label: 'College Logo',
              fileName:
                  isCloud ? logoAsset?.fileName : _engine.profile.logoFileName,
              previewBytes: _previewBytesByKind[AttachmentKind.logo],
              previewUrl: logoAsset != null
                  ? _signedUrlByAttachmentId[logoAsset.id]
                  : null,
              isPdf: logoAsset?.isPdf ?? false,
              icon: Icons.image_outlined,
              onPick: logoAsset != null
                  ? () => _openCloudAsset(logoAsset)
                  : _pickLogo,
              onRemove: () {
                if (logoAsset != null) {
                  _removeCloudAsset(logoAsset);
                  return;
                }
                setState(() {
                  _previewBytesByKind.remove(AttachmentKind.logo);
                  _engine.profile.logoPath = null;
                  _engine.profile.logoFileName = null;
                });
                _engine.refresh();
              },
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: _FileUploadTile(
              label: 'Campus Photo',
              fileName:
                  isCloud ? photoAsset?.fileName : _engine.profile.photoFileName,
              previewBytes: _previewBytesByKind[AttachmentKind.campusPhoto],
              previewUrl: photoAsset != null
                  ? _signedUrlByAttachmentId[photoAsset.id]
                  : null,
              isPdf: photoAsset?.isPdf ?? false,
              icon: Icons.camera_alt_outlined,
              onPick: photoAsset != null
                  ? () => _openCloudAsset(photoAsset)
                  : _pickPhoto,
              onRemove: () {
                if (photoAsset != null) {
                  _removeCloudAsset(photoAsset);
                  return;
                }
                setState(() {
                  _previewBytesByKind.remove(AttachmentKind.campusPhoto);
                  _engine.profile.collegePhotoPath = null;
                  _engine.profile.photoFileName = null;
                });
                _engine.refresh();
              },
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: _FileUploadTile(
              label: 'Layout Plan',
              fileName: isCloud
                  ? layoutAsset?.fileName
                  : _engine.profile.layoutFileName,
              previewBytes: _previewBytesByKind[AttachmentKind.layoutPlan],
              previewUrl: layoutAsset != null
                  ? _signedUrlByAttachmentId[layoutAsset.id]
                  : null,
              isPdf: layoutAsset?.isPdf ?? false,
              icon: Icons.map_outlined,
              onPick: layoutAsset != null
                  ? () => _openCloudAsset(layoutAsset)
                  : _pickLayoutPlan,
              onRemove: () {
                if (layoutAsset != null) {
                  _removeCloudAsset(layoutAsset);
                  return;
                }
                setState(() {
                  _previewBytesByKind.remove(AttachmentKind.layoutPlan);
                  _engine.profile.layoutPlanPath = null;
                  _engine.profile.layoutFileName = null;
                });
                _engine.refresh();
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.textMuted),
          const SizedBox(width: AppSpacing.xs),
          SizedBox(
            width: 98,
            child: Text(
              label,
              style: AppTypography.bodySmall,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;

  const _StatPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      backgroundColor: AppColors.cardBg,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm - 2,
        vertical: AppSpacing.xs + 2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: AppTypography.meta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTypography.labelLarge.copyWith(fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String title;
  final IconData icon;

  const _SectionLabel({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: AppSpacing.xs - 2),
        Flexible(
          child: Text(
            title,
            style: AppTypography.labelLarge.copyWith(fontSize: 13.5),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacing.sm - 2),
        const Expanded(
          child: Divider(
            height: 1,
            thickness: 1,
            color: AppColors.borderDivider,
          ),
        ),
      ],
    );
  }
}

class _FileUploadTile extends StatelessWidget {
  final String label;
  final String? fileName;
  final Uint8List? previewBytes;
  final String? previewUrl;
  final bool isPdf;
  final IconData icon;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  const _FileUploadTile({
    required this.label,
    required this.fileName,
    this.previewBytes,
    this.previewUrl,
    this.isPdf = false,
    required this.icon,
    required this.onPick,
    required this.onRemove,
  });

  Widget _buildPreviewVisual(bool hasFile) {
    if (!hasFile) {
      return Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(AppRadius.sm + 2),
        ),
        child: Icon(icon, size: 20, color: AppColors.textMuted),
      );
    }

    Widget thumbnail;
    if (previewBytes != null) {
      thumbnail = Image.memory(
        previewBytes!,
        width: 48,
        height: 48,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Icon(
          icon,
          size: 22,
          color: AppColors.primaryDark,
        ),
      );
    } else if (previewUrl != null) {
      thumbnail = Image.network(
        previewUrl!,
        width: 48,
        height: 48,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Icon(
          icon,
          size: 22,
          color: AppColors.primaryDark,
        ),
      );
    } else {
      thumbnail = Icon(
        isPdf ? Icons.picture_as_pdf_rounded : Icons.image_rounded,
        size: 22,
        color: AppColors.primaryDark,
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(AppRadius.sm + 2),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.35),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: thumbnail,
        ),
        Positioned(
          right: -4,
          bottom: -4,
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.cardBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_rounded,
              size: 16,
              color: AppColors.success,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasFile = fileName != null && fileName!.isNotEmpty;

    return AppCard(
      onTap: onPick,
      backgroundColor: hasFile ? AppColors.primaryLight : AppColors.cardBg,
      borderColor: hasFile
          ? AppColors.primary.withValues(alpha: 0.45)
          : AppColors.borderSubtle,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.sm,
      ),
      child: Stack(
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(width: double.infinity),
              _buildPreviewVisual(hasFile),
              const SizedBox(height: AppSpacing.xs),
              Text(
                label,
                style: AppTypography.meta.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: hasFile ? AppColors.primaryDark : AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              if (hasFile) ...[
                Text(
                  'Uploaded',
                  style: AppTypography.meta.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  fileName!,
                  style: AppTypography.meta,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ] else
                Container(
                  margin: const EdgeInsets.only(top: 2),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryLight,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    'Upload',
                    style: AppTypography.meta.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondaryDark,
                    ),
                  ),
                ),
            ],
          ),
          if (hasFile)
            Positioned(
              top: 0,
              right: 0,
              child: InkWell(
                onTap: onRemove,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppColors.cardBg.withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 13,
                    color: AppColors.error,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
