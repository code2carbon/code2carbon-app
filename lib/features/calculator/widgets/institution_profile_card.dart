import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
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

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message ?? 'Updated.'),
        backgroundColor: res.success ? AppColors.primary : AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openWorkspaceSwitcher() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const WorkspaceSwitcherSheet(),
    );
  }

  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    if (_workspace.hasActiveWorkspace) {
      final bytes = await picked.readAsBytes();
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
    if (_workspace.hasActiveWorkspace) {
      final bytes = await picked.readAsBytes();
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
    if (_workspace.hasActiveWorkspace) {
      final bytes = await file.readAsBytes();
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message ?? 'Done'),
        backgroundColor: res.success ? AppColors.primary : AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openCloudAsset(InstitutionAttachment asset) async {
    final res = await _attachmentProvider.getSignedUrl(asset);
    if (!mounted) return;
    if (!res.success || res.url == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message ?? 'Unable to open file.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message ?? 'Removed.'),
        backgroundColor: res.success ? AppColors.primary : AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static const _fieldStyle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.dark,
  );

  InputDecoration _inputDeco(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      isDense: true,
      labelStyle: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
      ),
      floatingLabelStyle: GoogleFonts.inter(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        color: AppColors.primary,
      ),
      prefixIcon:
          Icon(icon, size: 17, color: AppColors.primary.withValues(alpha: 0.8)),
      prefixIconConstraints: const BoxConstraints(minWidth: 38, minHeight: 38),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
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
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.apartment_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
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
                        style: AppTypography.displaySmall.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              isCloud
                  ? 'Synced from your selected institution workspace (${_workspace.activePeriod?.name ?? 'No period'}).'
                  : 'Guest Preview Mode • Sign in to load your institution workspace.',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: 18),

            if (isCloud) ...[
              _buildCloudInstitutionSection(activeInst),
            ] else ...[
              _buildGuestFormSection(),
            ],

            const SizedBox(height: 24),
            const _SectionLabel(
              title: 'Institutional Assets & Branding',
              icon: Icons.attach_file_rounded,
            ),
            const SizedBox(height: 6),
            Text(
              'Uploaded College Logo appears automatically on generated PDF audit reports.',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: 12),
            _buildAttachmentRow(isCloud),
            const SizedBox(height: 16),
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
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    InstitutionService.displayTypeLabel(inst.institutionType),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF065F46),
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _openWorkspaceSwitcher,
                      icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                      label: const Text('Change'),
                    ),
                    if (canEdit) ...[
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: () {
                          _syncControllersFromSource();
                          setState(() => _isEditingCloud = true);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Edit'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            _InfoRow(
              icon: Icons.location_on_outlined,
              label: 'Location',
              value:
                  fullAddress.isNotEmpty ? fullAddress : 'Address not added',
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
            const Divider(height: 20),
            Row(
              children: [
                Expanded(
                  child: _StatPill(
                    label: 'Students',
                    value: '${inst.studentCount ?? 0}',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatPill(
                    label: 'Faculty / Staff',
                    value: '${inst.facultyCount ?? 0}',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatPill(
                    label: 'Population',
                    value: '${inst.totalPopulation ?? 0}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _StatPill(
                    label: 'Campus Area',
                    value:
                        '${(inst.campusArea ?? 0).toStringAsFixed(1)} acres',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatPill(
                    label: 'Built-Up Area',
                    value: '${(inst.builtUpArea ?? 0).toStringAsFixed(0)} m²',
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Edit Institution Profile',
                style: AppTypography.titleMedium.copyWith(fontSize: 15),
              ),
              TextButton(
                onPressed: _isSavingCloud
                    ? null
                    : () {
                        _syncControllersFromSource();
                        setState(() => _isEditingCloud = false);
                      },
                child: const Text('Cancel'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _nameController,
            style: _fieldStyle,
            decoration: _inputDeco('Institution Name', Icons.school_outlined),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: InstitutionService.institutionTypes
                    .any((t) => t.value == _selectedType)
                ? _selectedType
                : 'educational',
            decoration:
                _inputDeco('Institution Type', Icons.category_outlined),
            items: InstitutionService.institutionTypes
                .map(
                  (t) => DropdownMenuItem<String>(
                    value: t.value,
                    child: Text(t.label, style: _fieldStyle),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _selectedType = v);
            },
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _addressController,
            style: _fieldStyle,
            decoration: _inputDeco('Address', Icons.location_on_outlined),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _cityController,
                  style: _fieldStyle,
                  decoration: _inputDeco('City', Icons.location_city_outlined),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _stateController,
                  style: _fieldStyle,
                  decoration: _inputDeco('State', Icons.map_outlined),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _pincodeController,
                  style: _fieldStyle,
                  decoration: _inputDeco('Pincode', Icons.pin_drop_outlined),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _countryController,
                  style: _fieldStyle,
                  decoration: _inputDeco('Country', Icons.public_outlined),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _emailController,
                  style: _fieldStyle,
                  keyboardType: TextInputType.emailAddress,
                  decoration:
                      _inputDeco('Contact Email', Icons.email_outlined),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _contactController,
                  style: _fieldStyle,
                  decoration:
                      _inputDeco('Contact Phone', Icons.phone_outlined),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _websiteController,
            style: _fieldStyle,
            decoration: _inputDeco('Website', Icons.language_outlined),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _campusAreaController,
                  style: _fieldStyle,
                  keyboardType: TextInputType.number,
                  decoration:
                      _inputDeco('Campus (acres)', Icons.landscape_outlined),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _builtUpAreaController,
                  style: _fieldStyle,
                  keyboardType: TextInputType.number,
                  decoration: _inputDeco(
                      'Built-up (m²)', Icons.square_foot_outlined),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _studentsController,
                  style: _fieldStyle,
                  keyboardType: TextInputType.number,
                  decoration: _inputDeco('Students', Icons.person_outline),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _facultyController,
                  style: _fieldStyle,
                  keyboardType: TextInputType.number,
                  decoration: _inputDeco('Faculty', Icons.badge_outlined),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _populationController,
                  style: _fieldStyle,
                  keyboardType: TextInputType.number,
                  decoration: _inputDeco('Total Pop.', Icons.groups_outlined),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isSavingCloud ? null : _saveCloudProfile,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
            icon: _isSavingCloud
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save_outlined, size: 18),
            label: Text(_isSavingCloud
                ? 'Saving Profile...'
                : 'Save Changes to Cloud'),
          ),
        ],
      ),
    );
  }

  Widget _buildGuestFormSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionLabel(
            title: 'Identity & Contact', icon: Icons.badge_outlined),
        const SizedBox(height: 12),
        TextFormField(
          controller: _nameController,
          style: _fieldStyle,
          decoration: _inputDeco('Institution Name', Icons.school_outlined),
          onChanged: (_) => _saveGuestProfile(),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: _addressController,
          style: _fieldStyle,
          decoration: _inputDeco('Campus Address', Icons.location_on_outlined),
          onChanged: (_) => _saveGuestProfile(),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _contactController,
                style: _fieldStyle,
                decoration: _inputDeco('Contact (+91)', Icons.phone_outlined),
                onChanged: (_) => _saveGuestProfile(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                controller: _emailController,
                style: _fieldStyle,
                keyboardType: TextInputType.emailAddress,
                decoration: _inputDeco('Official Email', Icons.email_outlined),
                onChanged: (_) => _saveGuestProfile(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const _SectionLabel(
            title: 'Demographics & Campus Area', icon: Icons.groups_outlined),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _campusAreaController,
                style: _fieldStyle,
                keyboardType: TextInputType.number,
                decoration: _inputDeco(
                    'Campus Area (acres)', Icons.landscape_outlined),
                onChanged: (_) => _saveGuestProfile(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                controller: _builtUpAreaController,
                style: _fieldStyle,
                keyboardType: TextInputType.number,
                decoration: _inputDeco(
                    'Built-up Area (m²)', Icons.square_foot_outlined),
                onChanged: (_) => _saveGuestProfile(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _populationController,
                style: _fieldStyle,
                keyboardType: TextInputType.number,
                decoration:
                    _inputDeco('Total Population', Icons.groups_outlined),
                onChanged: (_) => _saveGuestProfile(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                controller: _studentsController,
                style: _fieldStyle,
                keyboardType: TextInputType.number,
                decoration:
                    _inputDeco('Students Count', Icons.person_outline),
                onChanged: (_) => _saveGuestProfile(),
              ),
            ),
          ],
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

    return Row(
      children: [
        Expanded(
          child: _FileUploadTile(
            label: 'College Logo',
            fileName: isCloud ? logoAsset?.fileName : _engine.profile.logoFileName,
            icon: Icons.image_outlined,
            onPick:
                logoAsset != null ? () => _openCloudAsset(logoAsset) : _pickLogo,
            onRemove: () {
              if (logoAsset != null) {
                _removeCloudAsset(logoAsset);
                return;
              }
              setState(() {
                _engine.profile.logoPath = null;
                _engine.profile.logoFileName = null;
              });
              _engine.refresh();
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _FileUploadTile(
            label: 'Campus Photo',
            fileName:
                isCloud ? photoAsset?.fileName : _engine.profile.photoFileName,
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
                _engine.profile.collegePhotoPath = null;
                _engine.profile.photoFileName = null;
              });
              _engine.refresh();
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _FileUploadTile(
            label: 'Layout Plan',
            fileName:
                isCloud ? layoutAsset?.fileName : _engine.profile.layoutFileName,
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
                _engine.profile.layoutPlanPath = null;
                _engine.profile.layoutFileName = null;
              });
              _engine.refresh();
            },
          ),
        ),
      ],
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
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: AppColors.textMuted),
          const SizedBox(width: 8),
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: AppTypography.bodySmall.copyWith(fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.dark,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.lightBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.bodySmall.copyWith(fontSize: 11)),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.dark,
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
        Icon(icon, size: 15, color: AppColors.primary),
        const SizedBox(width: 6),
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            letterSpacing: 0.1,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            height: 1,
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
  final IconData icon;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  const _FileUploadTile({
    required this.label,
    required this.fileName,
    required this.icon,
    required this.onPick,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final hasFile = fileName != null && fileName!.isNotEmpty;

    return InkWell(
      onTap: onPick,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 90,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: hasFile ? AppColors.primaryLight : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: hasFile
                ? AppColors.primary.withValues(alpha: 0.35)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: hasFile ? AppColors.primaryDark : AppColors.textMuted,
                ),
                if (hasFile) ...[
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: onRemove,
                    child: const Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: Color(0xFFEF4444),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 5),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: hasFile ? AppColors.primaryDark : AppColors.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              hasFile ? fileName! : 'Upload',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: hasFile ? AppColors.primary : AppColors.secondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
