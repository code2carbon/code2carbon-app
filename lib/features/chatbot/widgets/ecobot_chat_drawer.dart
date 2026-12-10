import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../../attachments/providers/attachment_provider.dart';
import '../../calculator/providers/calculation_snapshot_provider.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../../reports/providers/report_provider.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class EcoBotChatDrawer extends StatefulWidget {
  const EcoBotChatDrawer({super.key});

  @override
  State<EcoBotChatDrawer> createState() => _EcoBotChatDrawerState();
}

class _EcoBotChatDrawerState extends State<EcoBotChatDrawer> {
  final List<ChatMessage> _messages = [
    ChatMessage(
      text:
          'Hello! I am EcoBot, your institutional sustainability assistant. '
          'Ask me anything about greenhouse gas accounting, ISO 14064-1, Scope 1-3 math, or tap a quick question below.',
      isUser: false,
    ),
  ];

  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _inputFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _inputFocusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _inputFocusNode.removeListener(_onFocusChanged);
    _inputFocusNode.dispose();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (_inputFocusNode.hasFocus) {
      _scrollToBottom();
    }
  }

  String _buildLiveFootprintSummary() {
    final workspace = WorkspaceProvider();
    if (!workspace.hasActiveWorkspace || workspace.activeInstitution == null) {
      return 'You are currently viewing Guest Preview mode. Sign in and select an institution workspace to inspect your saved Supabase emissions, attachments, and PDF report versions.';
    }

    final inst = workspace.activeInstitution!;
    final period = workspace.activePeriod;
    final snapProvider = CalculationSnapshotProvider();
    final snap = snapProvider.savedSnapshot ??
        snapProvider.computeLiveSnapshot(workspace);
    final reports = ReportProvider().reports;
    final attachments = AttachmentProvider().items;

    return '${inst.name} (${period?.name ?? 'Active Period'}):\n'
        '• Scope 1 (Direct): ${snap.scope1Tons.toStringAsFixed(2)} tCO₂e\n'
        '• Scope 2 (Electricity): ${snap.scope2Tons.toStringAsFixed(2)} tCO₂e\n'
        '• Scope 3 (Indirect): ${snap.scope3Tons.toStringAsFixed(2)} tCO₂e\n'
        '• Gross Emissions: ${snap.grossTons.toStringAsFixed(2)} tCO₂e\n'
        '• Clean Offsets & Sinks: -${snap.offsetsTons.toStringAsFixed(2)} tCO₂e\n'
        '• Net Footprint: ${snap.netTons.toStringAsFixed(2)} tCO₂e\n'
        '• Evidence Files: ${attachments.length} • Archived Reports: ${reports.length}';
  }

  static const List<
      ({
        IconData icon,
        String label,
        String q,
        String a,
        List<String> keywords,
      })> _qa = [
    (
      icon: Icons.hub_outlined,
      label: 'Scope 1, 2 & 3 Emissions',
      q: 'What are Scope 1, 2, and 3 emissions?',
      a: '• Scope 1 (Direct): Emissions from institute-owned vehicles, diesel backup generators, and dining hall LPG cooking.\n\n'
          '• Scope 2 (Energy): Indirect emissions from purchased grid electricity consumed on campus (CEA Factor: 0.792 kg CO₂/kWh).\n\n'
          '• Scope 3 (Value Chain): Commuting by staff/students, administrative paper usage, water distribution, and waste disposal.',
      keywords: [
        'scope',
        'direct',
        'indirect',
        'emissions',
        'scope 1',
        'scope 2',
        'scope 3',
      ],
    ),
    (
      icon: Icons.bolt_outlined,
      label: 'Electricity Carbon Math',
      q: 'How is electricity carbon footprint calculated?',
      a: 'Purchased electricity calculation:\n\n'
          '• Formula: Monthly Electricity (kWh) × 0.792 kg CO₂/kWh (CEA India Baseline Database v19).\n'
          '• Conversion: Divide kg by 1,000 to get metric tons (tCO₂e).\n'
          '• Example: 50,000 kWh × 0.792 = 39,600 kg (39.6 tCO₂e).',
      keywords: ['electricity', 'kwh', 'power', 'grid', 'energy', 'electric'],
    ),
    (
      icon: Icons.park_outlined,
      label: 'Tree Sequestration Math',
      q: 'How many trees are needed to offset 1 ton of CO₂?',
      a: 'Tree carbon sequestration:\n\n'
          '• Per Tree Rate: 1 mature broadleaf tree (Neem, Peepal, Banyan) absorbs ~45–60 kg CO₂/yr.\n'
          '• Offset Target: Offsetting 1 metric ton (1,000 kg) CO₂e requires ~20–45 mature trees over one full year.',
      keywords: [
        'tree',
        'trees',
        'plant',
        'sequestration',
        'absorption',
        'offset 1 ton',
      ],
    ),
    (
      icon: Icons.solar_power_outlined,
      label: 'Solar Panel Offsets',
      q: 'How do rooftop solar panels reduce campus emissions?',
      a: 'Solar PV Clean Offsets:\n\n'
          '• Avoided Grid Coal: Every 1 kWh of solar electricity generated displaces 0.792 kg CO₂ from fossil grid power.\n'
          '• Typical Impact: A 50 kW rooftop solar array (~6,200 kWh/mo) avoids ~58.9 metric tons CO₂e per year.',
      keywords: ['solar', 'panel', 'pv', 'clean energy', 'renewable'],
    ),
    (
      icon: Icons.verified_outlined,
      label: 'ISO 14064 & GHG Protocol',
      q: 'What standards does Code2Carbon use?',
      a: 'Authoritative sustainability frameworks used in Code2Carbon:\n\n'
          '• GHG Protocol Corporate Standard: Global organizational greenhouse gas accounting baseline.\n'
          '• ISO 14064-1: Institutional quantification and reporting compliance specification.\n'
          '• CEA CO₂ Baseline Database: Official grid emission factors for Indian power systems.',
      keywords: [
        'iso',
        'standard',
        'ghg',
        'protocol',
        'compliance',
        'framework',
        'audit',
      ],
    ),
    (
      icon: Icons.flag_outlined,
      label: 'Campus Net-Zero Roadmap',
      q: 'What are the top actionable steps for campus net-zero?',
      a: 'Top 5 Actionable Steps for Net-Zero:\n\n'
          '• 1. Rooftop Solar PV: Offset 30%+ of purchased grid power.\n'
          '• 2. EV Campus Fleet: Replace diesel shuttles with electric vehicles.\n'
          '• 3. Smart LED Retrofits: Cut lighting & HVAC electricity by 15%.\n'
          '• 4. 100% Paperless Campus: Digital exams, admissions & admin.\n'
          '• 5. Composting & Recycling: Divert organic waste to campus bio-composters.',
      keywords: [
        'net-zero',
        'net zero',
        'roadmap',
        'steps',
        'action',
        'strategy',
        'reduce',
      ],
    ),
  ];

  void _askQuestion(String question, String answer) {
    setState(() {
      _messages.add(ChatMessage(text: question, isUser: true));
      _messages.add(ChatMessage(text: answer, isUser: false));
    });
    _scrollToBottom();
  }

  void _handleSubmittedText(String text) {
    final query = text.trim();
    if (query.isEmpty) return;
    _textController.clear();

    final lower = query.toLowerCase();
    if (lower.contains('my ') ||
        lower.contains('summary') ||
        lower.contains('campus') ||
        lower.contains('footprint') ||
        lower.contains('report') ||
        lower.contains('status')) {
      _askQuestion(query, _buildLiveFootprintSummary());
      return;
    }

    String bestAnswer = _buildLiveFootprintSummary();
    for (final item in _qa) {
      if (item.keywords.any((k) => lower.contains(k))) {
        bestAnswer = item.a;
        break;
      }
    }

    _askQuestion(query, bestAnswer);
  }

  void _clearChat() {
    setState(() {
      _messages
        ..clear()
        ..add(
          ChatMessage(
            text: 'Chat cleared. How can I assist you?',
            isUser: false,
          ),
        );
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final maxExtent = _scrollController.position.maxScrollExtent;
      if (MediaQuery.disableAnimationsOf(context)) {
        _scrollController.jumpTo(maxExtent);
      } else {
        _scrollController.animateTo(
          maxExtent,
          duration: AppDurations.feedback,
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final sheetHeight = MediaQuery.sizeOf(context).height * 0.88;

    return Material(
      color: AppColors.cardBg,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadius.xl),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: sheetHeight),
        child: Column(
          children: [
            _EcoBotHeader(
              onClear: _clearChat,
              onClose: () => Navigator.pop(context),
            ),
            const Divider(height: 1, color: AppColors.borderDivider),

            _QuickPromptsStrip(
              prompts: _qa,
              onSelectSummary: () => _askQuestion(
                'Show my active campus carbon summary',
                _buildLiveFootprintSummary(),
              ),
              onSelectPrompt: (q, a) => _askQuestion(q, a),
            ),
            const Divider(height: 1, color: AppColors.borderDivider),

            // Chat thread on restrained #F7F9F7 surface
            Expanded(
              child: Container(
                color: AppColors.lightBg,
                child: ListView.builder(
                  controller: _scrollController,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    return _ChatBubble(message: _messages[index]);
                  },
                ),
              ),
            ),

            // Composer & isolated keyboard spacer (keeps chips/chat zero-rebuild during IME animation)
            _ChatComposer(
              controller: _textController,
              focusNode: _inputFocusNode,
              onSubmitted: _handleSubmittedText,
            ),
            const _KeyboardInsetSpacer(),
          ],
        ),
      ),
    );
  }
}

/// Only this minimal leaf widget rebuilds on each IME frame so keyboard rise stays 60fps.
class _KeyboardInsetSpacer extends StatelessWidget {
  const _KeyboardInsetSpacer();

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    if (inset > 0) {
      return SizedBox(height: inset);
    }
    return const SafeArea(top: false, child: SizedBox.shrink());
  }
}

class _EcoBotHeader extends StatelessWidget {
  final VoidCallback onClear;
  final VoidCallback onClose;

  const _EcoBotHeader({
    required this.onClear,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          margin: const EdgeInsets.only(
            top: AppSpacing.sm,
            bottom: AppSpacing.xxs,
          ),
          width: 42,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.textMuted.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xxs,
            AppSpacing.xs,
            AppSpacing.xs + 2,
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: Color(0xFF2563EB),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 19,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'EcoBot Assistant',
                      style: AppTypography.titleMedium.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: AppColors.success,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Live Workspace & Methodology Guide',
                            style: AppTypography.meta.copyWith(
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              AppIconButton(
                icon: Icons.delete_outline_rounded,
                tooltip: 'Clear Chat',
                color: AppColors.textSecondary,
                onPressed: onClear,
              ),
              AppIconButton(
                icon: Icons.close_rounded,
                tooltip: 'Close',
                color: AppColors.textSecondary,
                onPressed: onClose,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickPromptsStrip extends StatelessWidget {
  final List<
      ({
        IconData icon,
        String label,
        String q,
        String a,
        List<String> keywords,
      })> prompts;
  final VoidCallback onSelectSummary;
  final void Function(String q, String a) onSelectPrompt;

  const _QuickPromptsStrip({
    required this.prompts,
    required this.onSelectSummary,
    required this.onSelectPrompt,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.cardBg,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: ActionChip(
                label: const Text('📊 My Campus Summary'),
                labelStyle: AppTypography.meta.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
                ),
                backgroundColor: AppColors.primaryLight,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.35),
                  ),
                ),
                onPressed: onSelectSummary,
              ),
            ),
            ...prompts.map((item) {
              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.xs),
                child: ActionChip(
                  avatar: Icon(
                    item.icon,
                    size: 15,
                    color: const Color(0xFF2563EB),
                  ),
                  label: Text(item.label),
                  labelStyle: AppTypography.meta.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  backgroundColor: AppColors.lightBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    side: const BorderSide(color: AppColors.borderSubtle),
                  ),
                  onPressed: () => onSelectPrompt(item.q, item.a),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _ChatComposer extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onSubmitted;

  const _ChatComposer({
    required this.controller,
    required this.focusNode,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.cardBg,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs + 2,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.lightBg,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                style: AppTypography.inputField,
                textInputAction: TextInputAction.send,
                maxLines: 3,
                minLines: 1,
                decoration: InputDecoration(
                  hintText: 'Ask EcoBot anything...',
                  hintStyle: AppTypography.inputHint,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm - 2,
                  ),
                ),
                onSubmitted: onSubmitted,
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, val, _) {
                final hasText = val.text.trim().isNotEmpty;
                return Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Tooltip(
                    message: 'Send message',
                    child: Material(
                      color: hasText
                          ? const Color(0xFF2563EB)
                          : AppColors.primary,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => onSubmitted(controller.text),
                        child: const SizedBox(
                          width: 40,
                          height: 40,
                          child: Icon(
                            Icons.arrow_upward_rounded,
                            color: Colors.white,
                            size: 19,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final ChatMessage message;

  const _ChatBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final timeStr = DateFormat('HH:mm').format(message.timestamp);
    final maxBubbleWidth = MediaQuery.sizeOf(context).width * 0.80;

    if (isUser) {
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Align(
          alignment: Alignment.centerRight,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxBubbleWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(AppRadius.lg),
                      topRight: Radius.circular(AppRadius.lg),
                      bottomLeft: Radius.circular(AppRadius.lg),
                      bottomRight: Radius.circular(4),
                    ),
                  ),
                  child: Text(
                    message.text,
                    style: AppTypography.bodyMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  timeStr,
                  style: AppTypography.meta.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 2, right: AppSpacing.xs),
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB).withValues(alpha: 0.1),
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFF2563EB).withValues(alpha: 0.25),
              ),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              size: 14,
              color: Color(0xFF2563EB),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxBubbleWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4),
                          topRight: Radius.circular(AppRadius.lg),
                          bottomLeft: Radius.circular(AppRadius.lg),
                          bottomRight: Radius.circular(AppRadius.lg),
                        ),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: _FormattedBotResponse(text: message.text),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'EcoBot · $timeStr',
                      style: AppTypography.meta.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Renders structured EcoBot bullets and highlighted key-value segments
/// while preserving plain text accessibility for finders and screen readers.
class _FormattedBotResponse extends StatelessWidget {
  final String text;

  const _FormattedBotResponse({required this.text});

  @override
  Widget build(BuildContext context) {
    final baseStyle = AppTypography.bodyMedium.copyWith(
      color: AppColors.textPrimary,
      height: 1.48,
    );
    final boldStyle = baseStyle.copyWith(fontWeight: FontWeight.w700);
    final lines = text.split('\n');
    final spans = <InlineSpan>[];

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (i > 0) spans.add(const TextSpan(text: '\n'));

      if (line.startsWith('• ')) {
        final content = line.substring(2);
        final colonIdx = content.indexOf(': ');
        spans.add(
          TextSpan(
            text: '• ',
            style: boldStyle.copyWith(color: AppColors.primary),
          ),
        );
        if (colonIdx > 0 && colonIdx < 36) {
          spans.add(
            TextSpan(
              text: content.substring(0, colonIdx + 1),
              style: boldStyle,
            ),
          );
          spans.add(
            TextSpan(
              text: content.substring(colonIdx + 1),
              style: baseStyle,
            ),
          );
        } else {
          spans.add(TextSpan(text: content, style: baseStyle));
        }
      } else if (line.endsWith(':') && line.length < 48) {
        spans.add(TextSpan(text: line, style: boldStyle));
      } else {
        spans.add(TextSpan(text: line, style: baseStyle));
      }
    }

    return Text.rich(TextSpan(children: spans));
  }
}
