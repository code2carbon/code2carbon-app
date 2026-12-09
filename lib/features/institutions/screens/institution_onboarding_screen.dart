import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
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
    FocusScope.of(context).unfocus();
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

    AppSnackBar.success(
      context,
      res.message ?? 'Institution workspace created.',
    );

    if (widget.allowClose && Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<void> _handleJoinAccept() async {
    FocusScope.of(context).unfocus();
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

    AppSnackBar.success(
      context,
      res.message ?? 'Joined institution successfully.',
    );

    if (widget.allowClose && Navigator.canPop(context)) {
      Navigator.pop(context);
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
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: widget.allowClose
          ? AppBar(
              title: const Text('New Institution Workspace'),
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(1),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: AppColors.borderSubtle,
                ),
              ),
            )
          : null,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _workspace,
          builder: (context, _) {
            final isSubmitting = _workspace.isCreating;
            final accountEmail = _auth.currentUser.email;

            return SingleChildScrollView(
              padding: AppSpacing.screenPadding,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Distinctive Title Hero Card (important overview anchored at top)
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md + 2),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primaryDark, AppColors.primary],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.md),
                                  ),
                                  child: const Icon(
                                    Icons.apartment_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Institution Workspace Setup',
                                        style:
                                            AppTypography.displaySmall.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (accountEmail.isNotEmpty) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          'Signed in as $accountEmail',
                                          style: AppTypography.bodySmall.copyWith(
                                            color: Colors.white
                                                .withValues(alpha: 0.88),
                                            fontWeight: FontWeight.w500,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Each institution has an isolated carbon ledger, staff roles, and reporting periods. Create a campus workspace or join an existing one.',
                              style: AppTypography.bodySmall.copyWith(
                                color: Colors.white.withValues(alpha: 0.92),
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // Sleek Segmented Switcher (replaces double card boxes)
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _OnboardingSegmentButton(
                                label: 'Create Institution',
                                icon: Icons.add_business_outlined,
                                isSelected:
                                    _selectedTab == OnboardingTab.create,
                                onTap: () => setState(
                                  () => _selectedTab = OnboardingTab.create,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: _OnboardingSegmentButton(
                                label: 'Join with Invite',
                                icon: Icons.mail_outline_rounded,
                                isSelected: _selectedTab == OnboardingTab.join,
                                onTap: () => setState(
                                  () => _selectedTab = OnboardingTab.join,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      if (_selectedTab == OnboardingTab.create)
                        _buildCreateForm(isSubmitting)
                      else
                        _buildJoinCard(),
                      const SizedBox(height: AppSpacing.lg),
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

  Widget _buildCreateForm(bool isSubmitting) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Institution Details',
                  style: AppTypography.titleMedium,
                ),
              ),
              const AppBadge(
                label: 'REQUIRED',
                tone: AppBadgeTone.primary,
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'You will be assigned as Owner and an initial reporting period will be activated.',
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),

          if (_errorMessage != null) ...[
            _OnboardingBanner(
              message: _errorMessage!,
              isError: true,
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          AppTextField(
            controller: _nameCtrl,
            label: 'Institution Name',
            hintText: 'e.g. Greenfield University',
            prefixIcon: Icons.school_outlined,
            requiredField: true,
            textInputAction: TextInputAction.next,
            validator: (v) => InstitutionService.validateRequiredName(
              v,
              label: 'Institution name',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          AppDropdownField<String>(
            label: 'Institution Type',
            prefixIcon: Icons.category_outlined,
            value: _institutionType,
            items: InstitutionService.institutionTypes
                .map(
                  (t) => DropdownMenuItem(
                    value: t.value,
                    child: Text(t.label),
                  ),
                )
                .toList(),
            onChanged: (val) {
              if (val != null) setState(() => _institutionType = val);
            },
          ),
          const SizedBox(height: AppSpacing.sm),

          AppTextField(
            controller: _addressCtrl,
            label: 'Street / Campus Address',
            prefixIcon: Icons.location_on_outlined,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: AppSpacing.sm),

          _buildResponsivePair(
            AppTextField(
              controller: _cityCtrl,
              label: 'City',
              textInputAction: TextInputAction.next,
            ),
            AppTextField(
              controller: _stateCtrl,
              label: 'State',
              textInputAction: TextInputAction.next,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          _buildResponsivePair(
            AppTextField(
              controller: _countryCtrl,
              label: 'Country',
              textInputAction: TextInputAction.next,
            ),
            AppTextField(
              controller: _pincodeCtrl,
              label: 'Pincode / ZIP',
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          AppTextField(
            controller: _emailCtrl,
            label: 'Contact Email',
            prefixIcon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: InstitutionService.validateOptionalEmail,
          ),
          const SizedBox(height: AppSpacing.sm),

          _buildResponsivePair(
            AppTextField(
              controller: _phoneCtrl,
              label: 'Contact Phone',
              prefixIcon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
            ),
            AppTextField(
              controller: _websiteCtrl,
              label: 'Website (Optional)',
              hintText: 'https://campus.edu',
              prefixIcon: Icons.language_outlined,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.next,
            ),
          ),

          const Divider(
            height: AppSpacing.xl + 4,
            color: AppColors.borderSubtle,
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Initial Reporting Period',
                  style: AppTypography.titleMedium,
                ),
              ),
              const AppBadge(
                label: 'ACTIVE CYCLE',
                tone: AppBadgeTone.success,
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Defines the fiscal or academic year for your first carbon inventory.',
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),

          AppTextField(
            controller: _periodNameCtrl,
            label: 'Reporting Period Name',
            hintText: 'e.g. FY 2026-27',
            prefixIcon: Icons.date_range_outlined,
            requiredField: true,
            textInputAction: TextInputAction.done,
            validator: (v) => InstitutionService.validateRequiredName(
              v,
              label: 'Reporting period name',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          _buildResponsivePair(
            AppDatePickerField(
              label: 'Start Date',
              selectedDate: _periodStart,
              pattern: 'dd MMM yyyy',
              onTap: () => _pickDate(isStart: true),
            ),
            AppDatePickerField(
              label: 'End Date',
              selectedDate: _periodEnd,
              pattern: 'dd MMM yyyy',
              onTap: () => _pickDate(isStart: false),
            ),
          ),

          const Divider(
            height: AppSpacing.xl + 4,
            color: AppColors.borderSubtle,
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Campus Scale & Population',
                  style: AppTypography.titleMedium,
                ),
              ),
              const AppBadge(
                label: 'OPTIONAL',
                tone: AppBadgeTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Used for per-capita and area-intensity carbon benchmarks.',
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),

          _buildResponsivePair(
            AppTextField(
              controller: _campusAreaCtrl,
              label: 'Campus Area (Acres)',
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.next,
              validator: (v) =>
                  InstitutionService.validateOptionalNonNegativeDouble(
                v,
                label: 'Campus area',
              ),
            ),
            AppTextField(
              controller: _builtUpAreaCtrl,
              label: 'Built-up Area (m²)',
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.next,
              validator: (v) =>
                  InstitutionService.validateOptionalNonNegativeDouble(
                v,
                label: 'Built-up area',
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          _buildResponsivePair(
            AppTextField(
              controller: _studentsCtrl,
              label: 'Students',
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              validator: (v) =>
                  InstitutionService.validateOptionalNonNegativeInt(
                v,
                label: 'Students',
              ),
            ),
            AppTextField(
              controller: _facultyCtrl,
              label: 'Faculty & Staff',
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              validator: (v) =>
                  InstitutionService.validateOptionalNonNegativeInt(
                v,
                label: 'Faculty',
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          AppTextField(
            controller: _populationCtrl,
            label: 'Total Campus Population',
            hintText: 'Combined students, faculty, and residential staff',
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            validator: (v) =>
                InstitutionService.validateOptionalNonNegativeInt(
              v,
              label: 'Population',
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          AppButton.primary(
            label: 'Create Institution & Open Workspace',
            icon: Icons.check_circle_outline_rounded,
            isLoading: isSubmitting,
            onPressed: _submitCreate,
          ),
        ],
      ),
    );
  }

  Widget _buildJoinCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Join Existing Institution', style: AppTypography.titleMedium),
        const SizedBox(height: 2),
        Text(
          'Ask your institution Owner or Admin to send an invitation to ${_auth.currentUser.email}.',
          style: AppTypography.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        if (_pendingInvites.isNotEmpty) ...[
          AppCard(
            backgroundColor: AppColors.primaryLight,
            borderColor: AppColors.primary.withValues(alpha: 0.25),
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.mark_email_unread_outlined,
                      size: 17,
                      color: AppColors.primaryDark,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      'Pending Invitations for Your Account',
                      style: AppTypography.labelLarge.copyWith(
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                for (final p in _pendingInvites)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      '• ${p.institutionName} (${p.role.toUpperCase()})',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        AppTextField(
          controller: _inviteTokenCtrl,
          label: 'Invitation Token',
          hintText: 'Paste secure invitation token',
          prefixIcon: Icons.vpn_key_outlined,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _handleJoinAccept(),
        ),
        const SizedBox(height: AppSpacing.md),
        if (_joinNotice != null) ...[
          _OnboardingBanner(
            message: _joinNotice!,
            isError: !_joinSuccess,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        AppButton.primary(
          label: 'Accept & Join Institution',
          icon: Icons.group_add_outlined,
          isLoading: _workspace.isLoading,
          onPressed: _handleJoinAccept,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton.outlined(
          label: 'Re-check Active Memberships',
          icon: Icons.refresh_rounded,
          expand: true,
          onPressed: () => _workspace.refreshWorkspace(),
        ),
      ],
    );
  }
}

class _OnboardingSegmentButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _OnboardingSegmentButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.cardBg : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.sm + 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm + 2),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.sm + 2),
            border: isSelected
                ? Border.all(color: AppColors.borderSubtle)
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: isSelected
                    ? AppColors.primaryDark
                    : AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelLarge.copyWith(
                    fontSize: 13,
                    color: isSelected
                        ? AppColors.primaryDark
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingBanner extends StatelessWidget {
  final String message;
  final bool isError;

  const _OnboardingBanner({
    required this.message,
    required this.isError,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isError ? const Color(0xFFFDEDEC) : AppColors.primaryLight;
    final borderColor = isError
        ? AppColors.error.withValues(alpha: 0.35)
        : AppColors.primary.withValues(alpha: 0.3);
    final accentColor = isError ? AppColors.error : AppColors.primaryDark;
    final icon = isError
        ? Icons.error_outline_rounded
        : Icons.check_circle_outline_rounded;

    return AppCard(
      backgroundColor: bgColor,
      borderColor: borderColor,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: accentColor),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              message,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
