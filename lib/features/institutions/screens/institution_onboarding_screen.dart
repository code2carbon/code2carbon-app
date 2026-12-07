import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../auth/providers/auth_provider.dart';
import '../../members/models/member_models.dart';
import '../models/institution_model.dart';
import '../providers/workspace_provider.dart';
import '../services/institution_service.dart';

enum OnboardingTab { create, join }

/// Post-login onboarding screen shown when the signed-in user has no active institution,
/// or opened manually to create an additional institution workspace.
class InstitutionOnboardingScreen extends StatefulWidget {
  final bool allowClose;
  final OnboardingTab initialTab;

  const InstitutionOnboardingScreen({
    super.key,
    this.allowClose = false,
    this.initialTab = OnboardingTab.create,
  });

  @override
  State<InstitutionOnboardingScreen> createState() =>
      _InstitutionOnboardingScreenState();
}

class _InstitutionOnboardingScreenState
    extends State<InstitutionOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _workspace = WorkspaceProvider();
  final _auth = AuthProvider();

  late OnboardingTab _selectedTab;

  // Institution form controllers
  final _nameCtrl = TextEditingController();
  String _institutionType = 'university';
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _countryCtrl = TextEditingController(text: 'India');
  final _pincodeCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();
  final _campusAreaCtrl = TextEditingController();
  final _builtUpAreaCtrl = TextEditingController();
  final _studentsCtrl = TextEditingController();
  final _facultyCtrl = TextEditingController();
  final _populationCtrl = TextEditingController();

  // Initial reporting period
  late TextEditingController _periodNameCtrl;
  late DateTime _periodStart;
  late DateTime _periodEnd;

  // Join invitation input
  final _inviteTokenCtrl = TextEditingController();
  String? _joinNotice;
  bool _joinSuccess = false;
  List<PendingInviteNotice> _pendingInvites = const [];

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
    final defaults = InstitutionService.defaultReportingPeriod();
    _periodNameCtrl = TextEditingController(text: defaults.name);
    _periodStart = defaults.startDate;
    _periodEnd = defaults.endDate;
    _emailCtrl.text = _auth.currentUser.email;
    _loadPendingInvites();
  }

  Future<void> _loadPendingInvites() async {
    final list = await _workspace.loadPendingInvitationsForUser();
    if (!mounted) return;
    setState(() => _pendingInvites = list);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _countryCtrl.dispose();
    _pincodeCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _websiteCtrl.dispose();
    _campusAreaCtrl.dispose();
    _builtUpAreaCtrl.dispose();
    _studentsCtrl.dispose();
    _facultyCtrl.dispose();
    _populationCtrl.dispose();
    _periodNameCtrl.dispose();
    _inviteTokenCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _periodStart : _periodEnd;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2015),
      lastDate: DateTime(2040),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _periodStart = picked;
      } else {
        _periodEnd = picked;
      }
    });
  }

  Future<void> _submitCreate() async {
    if (!_formKey.currentState!.validate()) return;

    final dateErr = InstitutionService.validatePeriodDates(
      _periodStart,
      _periodEnd,
    );
    if (dateErr != null) {
      setState(() => _errorMessage = dateErr);
      return;
    }

    setState(() => _errorMessage = null);

    final input = CreateInstitutionInput(
      name: _nameCtrl.text.trim(),
      institutionType: _institutionType,
      address: _addressCtrl.text.trim(),
      city: _cityCtrl.text.trim(),
      state: _stateCtrl.text.trim(),
      country: _countryCtrl.text.trim(),
      pincode: _pincodeCtrl.text.trim(),
      contactEmail: _emailCtrl.text.trim(),
      contactPhone: _phoneCtrl.text.trim(),
      website: _websiteCtrl.text.trim().isEmpty ? null : _websiteCtrl.text.trim(),
      campusArea: double.tryParse(_campusAreaCtrl.text.trim()),
      builtUpArea: double.tryParse(_builtUpAreaCtrl.text.trim()),
      studentCount: int.tryParse(_studentsCtrl.text.trim()),
      facultyCount: int.tryParse(_facultyCtrl.text.trim()),
      totalPopulation: int.tryParse(_populationCtrl.text.trim()),
      periodName: _periodNameCtrl.text.trim(),
      periodStartDate: _periodStart,
      periodEndDate: _periodEnd,
    );

    final res = await _workspace.createInstitution(input);
    if (!mounted) return;

    if (!res.success) {
      setState(() => _errorMessage = res.message);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message ?? 'Institution workspace created.'),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );

    if (widget.allowClose && Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<void> _handleJoinAccept() async {
    final token = _inviteTokenCtrl.text.trim();
    if (token.isEmpty) {
      setState(() {
        _joinSuccess = false;
        _joinNotice =
            'Enter the invitation token from your institution owner or admin.';
      });
      return;
    }

    setState(() {
      _joinNotice = null;
      _joinSuccess = false;
    });

    final res = await _workspace.acceptInvitationAndActivate(token);
    if (!mounted) return;

    if (!res.success) {
      setState(() {
        _joinSuccess = false;
        _joinNotice = res.message;
      });
      return;
    }

    setState(() {
      _joinSuccess = true;
      _joinNotice = res.message;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message ?? 'Joined institution successfully.'),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );

    if (widget.allowClose && Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd MMM yyyy');

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: widget.allowClose
          ? AppBar(
              title: const Text('New Institution Workspace'),
              backgroundColor: Colors.white,
              foregroundColor: AppColors.dark,
              elevation: 0,
            )
          : null,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _workspace,
          builder: (context, _) {
            final isSubmitting = _workspace.isCreating;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Welcome / Onboarding Banner
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF064E3B), Color(0xFF047857)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.apartment_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Institution Workspace Setup',
                                        style: AppTypography.titleMedium.copyWith(
                                          color: Colors.white,
                                          fontSize: 18,
                                        ),
                                      ),
                                      Text(
                                        'Signed in as ${_auth.currentUser.email}',
                                        style: AppTypography.bodySmall.copyWith(
                                          color: Colors.white.withValues(alpha: 0.85),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Each institution has its own isolated carbon ledger, staff roles, and reporting periods. Create a new institution or join an existing one via invitation.',
                              style: AppTypography.bodySmall.copyWith(
                                color: Colors.white.withValues(alpha: 0.9),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Mode Selector Cards
                      Row(
                        children: [
                          Expanded(
                            child: _OnboardingOptionCard(
                              title: 'Create Institution',
                              subtitle: 'Register campus & become Owner',
                              icon: Icons.add_business_rounded,
                              isSelected: _selectedTab == OnboardingTab.create,
                              onTap: () => setState(
                                () => _selectedTab = OnboardingTab.create,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _OnboardingOptionCard(
                              title: 'Join with Invite',
                              subtitle: 'Redeem staff invite token',
                              icon: Icons.mail_outline_rounded,
                              isSelected: _selectedTab == OnboardingTab.join,
                              onTap: () => setState(
                                () => _selectedTab = OnboardingTab.join,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      if (_selectedTab == OnboardingTab.create)
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Institution Details',
                                  style: AppTypography.titleMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'You will automatically be assigned as Owner and an initial reporting period will be activated.',
                                  style: AppTypography.bodySmall,
                                ),
                                const SizedBox(height: 14),

                                if (_errorMessage != null) ...[
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF2F2),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(0xFFFECACA),
                                      ),
                                    ),
                                    child: Text(
                                      _errorMessage!,
                                      style: const TextStyle(
                                        color: Color(0xFF991B1B),
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                ],

                                TextFormField(
                                  controller: _nameCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Institution Name *',
                                    hintText: 'e.g. Greenfield University',
                                    prefixIcon: Icon(Icons.school_outlined),
                                  ),
                                  validator: (v) =>
                                      InstitutionService.validateRequiredName(
                                    v,
                                    label: 'Institution name',
                                  ),
                                ),
                                const SizedBox(height: 12),

                                DropdownButtonFormField<String>(
                                  value: _institutionType,
                                  decoration: const InputDecoration(
                                    labelText: 'Institution Type',
                                    prefixIcon: Icon(Icons.category_outlined),
                                  ),
                                  items: InstitutionService.institutionTypes
                                      .map(
                                        (t) => DropdownMenuItem(
                                          value: t.value,
                                          child: Text(t.label),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _institutionType = val);
                                    }
                                  },
                                ),
                                const SizedBox(height: 12),

                                TextFormField(
                                  controller: _addressCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Street / Campus Address',
                                    prefixIcon: Icon(Icons.location_on_outlined),
                                  ),
                                ),
                                const SizedBox(height: 12),

                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: _cityCtrl,
                                        decoration: const InputDecoration(
                                          labelText: 'City',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: TextFormField(
                                        controller: _stateCtrl,
                                        decoration: const InputDecoration(
                                          labelText: 'State',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),

                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: _countryCtrl,
                                        decoration: const InputDecoration(
                                          labelText: 'Country',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: TextFormField(
                                        controller: _pincodeCtrl,
                                        keyboardType: TextInputType.number,
                                        decoration: const InputDecoration(
                                          labelText: 'Pincode / ZIP',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),

                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: _emailCtrl,
                                        keyboardType: TextInputType.emailAddress,
                                        decoration: const InputDecoration(
                                          labelText: 'Contact Email',
                                        ),
                                        validator: InstitutionService
                                            .validateOptionalEmail,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: TextFormField(
                                        controller: _phoneCtrl,
                                        keyboardType: TextInputType.phone,
                                        decoration: const InputDecoration(
                                          labelText: 'Contact Phone',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),

                                TextFormField(
                                  controller: _websiteCtrl,
                                  keyboardType: TextInputType.url,
                                  decoration: const InputDecoration(
                                    labelText: 'Website (Optional)',
                                    hintText: 'https://campus.edu',
                                  ),
                                ),
                                const SizedBox(height: 16),

                                Text(
                                  'Campus Scale & Population (Optional)',
                                  style: AppTypography.labelLarge.copyWith(
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 10),

                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: _campusAreaCtrl,
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        decoration: const InputDecoration(
                                          labelText: 'Campus Area (Acres)',
                                        ),
                                        validator: (v) => InstitutionService
                                            .validateOptionalNonNegativeDouble(
                                          v,
                                          label: 'Campus area',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: TextFormField(
                                        controller: _builtUpAreaCtrl,
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        decoration: const InputDecoration(
                                          labelText: 'Built-up Area (m²)',
                                        ),
                                        validator: (v) => InstitutionService
                                            .validateOptionalNonNegativeDouble(
                                          v,
                                          label: 'Built-up area',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),

                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: _studentsCtrl,
                                        keyboardType: TextInputType.number,
                                        decoration: const InputDecoration(
                                          labelText: 'Students',
                                        ),
                                        validator: (v) => InstitutionService
                                            .validateOptionalNonNegativeInt(
                                          v,
                                          label: 'Students',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TextFormField(
                                        controller: _facultyCtrl,
                                        keyboardType: TextInputType.number,
                                        decoration: const InputDecoration(
                                          labelText: 'Faculty/Staff',
                                        ),
                                        validator: (v) => InstitutionService
                                            .validateOptionalNonNegativeInt(
                                          v,
                                          label: 'Faculty',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TextFormField(
                                        controller: _populationCtrl,
                                        keyboardType: TextInputType.number,
                                        decoration: const InputDecoration(
                                          labelText: 'Total Pop.',
                                        ),
                                        validator: (v) => InstitutionService
                                            .validateOptionalNonNegativeInt(
                                          v,
                                          label: 'Population',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),

                                Text(
                                  'Initial Reporting Period',
                                  style: AppTypography.labelLarge.copyWith(
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 10),

                                TextFormField(
                                  controller: _periodNameCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Reporting Period Name *',
                                    hintText: 'e.g. FY 2026-27',
                                    prefixIcon: Icon(Icons.date_range_outlined),
                                  ),
                                  validator: (v) =>
                                      InstitutionService.validateRequiredName(
                                    v,
                                    label: 'Reporting period name',
                                  ),
                                ),
                                const SizedBox(height: 10),

                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () =>
                                            _pickDate(isStart: true),
                                        icon: const Icon(
                                          Icons.calendar_today_outlined,
                                          size: 16,
                                        ),
                                        label: Text(
                                          'Start: ${dateFmt.format(_periodStart)}',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () =>
                                            _pickDate(isStart: false),
                                        icon: const Icon(
                                          Icons.event_outlined,
                                          size: 16,
                                        ),
                                        label: Text(
                                          'End: ${dateFmt.format(_periodEnd)}',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),

                                ElevatedButton.icon(
                                  onPressed: isSubmitting ? null : _submitCreate,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: isSubmitting
                                      ? const SizedBox.shrink()
                                      : const Icon(Icons.check_circle_outline),
                                  label: isSubmitting
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                          ),
                                        )
                                      : const Text(
                                          'Create Institution & Open Workspace',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Join Existing Institution',
                                style: AppTypography.titleMedium,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Ask your institution Owner or Admin to send an invitation to ${_auth.currentUser.email}.',
                                style: AppTypography.bodySmall,
                              ),
                              const SizedBox(height: 14),
                              if (_pendingInvites.isNotEmpty) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFECFDF5),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFA7F3D0),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Pending Invitations for Your Account:',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12.5,
                                          color: Color(0xFF065F46),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      for (final p in _pendingInvites)
                                        Text(
                                          '• ${p.institutionName} (${p.role.toUpperCase()})',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF047857),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              TextFormField(
                                controller: _inviteTokenCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Invitation Token',
                                  hintText: 'Paste secure invitation token',
                                  prefixIcon: Icon(Icons.vpn_key_outlined),
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (_joinNotice != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: _joinSuccess
                                        ? const Color(0xFFECFDF5)
                                        : const Color(0xFFFEF2F2),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: _joinSuccess
                                          ? const Color(0xFFA7F3D0)
                                          : const Color(0xFFFECACA),
                                    ),
                                  ),
                                  child: Text(
                                    _joinNotice!,
                                    style: AppTypography.bodySmall.copyWith(
                                      color: _joinSuccess
                                          ? const Color(0xFF065F46)
                                          : const Color(0xFF991B1B),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              ElevatedButton.icon(
                                onPressed: _workspace.isLoading
                                    ? null
                                    : _handleJoinAccept,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 13,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(Icons.group_add_outlined),
                                label: const Text(
                                  'Accept & Join Institution',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: () => _workspace.refreshWorkspace(),
                                icon: const Icon(Icons.refresh_rounded, size: 18),
                                label: const Text('Re-check Active Memberships'),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _OnboardingOptionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _OnboardingOptionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryLight : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.borderSubtle,
            width: isSelected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: isSelected ? AppColors.primaryDark : AppColors.textSecondary,
              size: 22,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: isSelected ? AppColors.primaryDark : AppColors.dark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: AppTypography.bodySmall.copyWith(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

