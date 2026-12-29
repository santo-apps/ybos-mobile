import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/config_provider.dart';
import '../../widgets/common_widgets.dart';

class AiCopilotScreen extends StatefulWidget {
  const AiCopilotScreen({super.key});

  @override
  State<AiCopilotScreen> createState() => _AiCopilotScreenState();
}

class _AiCopilotScreenState extends State<AiCopilotScreen> {
  final _promptCtrl = TextEditingController();
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ConfigProvider>().fetchAiWorkspace();
    });
  }

  @override
  void dispose() {
    _promptCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _promptCtrl.text.trim();
    if (text.isEmpty) return;
    _promptCtrl.clear();
    await context.read<ConfigProvider>().sendCopilotMessage(text);
  }

  @override
  Widget build(BuildContext context) {
    final cfg = context.watch<ConfigProvider>();

    return Column(
      children: [
        Container(
          color: Colors.white,
          child: Row(
            children: [
              Expanded(
                child: PremiumTabBar(
                  labels: const ['Copilot Chat', 'Digests & Workspace'],
                  selectedIndex: _tabIndex,
                  onSelected: (i) => setState(() => _tabIndex = i),
                ),
              ),
              if (_tabIndex == 0 && cfg.copilotMessages.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: TextButton(
                    onPressed: cfg.clearCopilotChat,
                    child: const Text('Clear'),
                  ),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        if (cfg.errorMessage != null)
          ErrorBanner(
            message: cfg.errorMessage!,
            isForbidden: cfg.isForbidden,
            onDismiss: cfg.clearError,
          ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: KeyedSubtree(
              key: ValueKey(_tabIndex),
              child: _tabIndex == 0 ? _buildChat(cfg) : _buildWorkspace(cfg),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChat(ConfigProvider cfg) {
    return Column(
      children: [
        Expanded(
          child: cfg.copilotMessages.isEmpty
              ? const EmptyStateView(
                  icon: Icons.auto_awesome_rounded,
                  title: 'YBOS AI Copilot',
                  subtitle:
                      'Ask questions about your authorized tasks, HR workflows, or operational data.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: cfg.copilotMessages.length,
                  itemBuilder: (_, i) {
                    final msg = cfg.copilotMessages[i];
                    final isUser = msg['role'] == 'user';
                    return FadeSlideIn(
                      offsetY: 8,
                      child: Align(
                        alignment: isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 12,
                          ),
                          constraints: const BoxConstraints(maxWidth: 520),
                          decoration: BoxDecoration(
                            gradient: isUser ? AppTheme.accentGradient : null,
                            color: isUser ? null : Colors.white,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(18),
                              topRight: const Radius.circular(18),
                              bottomLeft: Radius.circular(isUser ? 18 : 4),
                              bottomRight: Radius.circular(isUser ? 4 : 18),
                            ),
                            border: isUser
                                ? null
                                : Border.all(color: AppTheme.cardBorder),
                            boxShadow: AppTheme.softShadow,
                          ),
                          child: Text(
                            msg['content'] ?? '',
                            style: TextStyle(
                              color:
                                  isUser ? Colors.white : AppTheme.textPrimary,
                              fontSize: 13.5,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
        Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppTheme.cardBorder)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _promptCtrl,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Ask YBOS Copilot...',
                        prefixIcon: Icon(
                          Icons.auto_awesome_outlined,
                          size: 19,
                          color: AppTheme.accentViolet,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: cfg.isLoading ? null : _send,
                      child: cfg.isLoading
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send_rounded, size: 19),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWorkspace(ConfigProvider cfg) {
    return RefreshIndicator(
      onRefresh: cfg.fetchAiWorkspace,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(
            title: 'AI Digests',
            subtitle: 'Automated role-scoped operational summaries',
            trailing: FilledButton.tonalIcon(
              onPressed: cfg.generateAiDigest,
              icon: const Icon(Icons.auto_awesome_rounded, size: 16),
              label: const Text('Generate'),
            ),
          ),
          const SizedBox(height: 12),
          if (cfg.aiDigests.isEmpty)
            const PremiumSurfaceCard(
              child: Text(
                'No AI digests generated yet.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
            )
          else
            ...cfg.aiDigests.map(
              (d) => GenericRecordCard(
                record: d,
                icon: Icons.summarize_outlined,
              ),
            ),
          if (cfg.aiUsage.isNotEmpty) ...[
            const SizedBox(height: 20),
            const SectionHeader(title: 'Usage Analytics'),
            const SizedBox(height: 10),
            PremiumSurfaceCard(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: cfg.aiUsage.entries
                    .where((e) => e.value is num || e.value is String)
                    .map((e) => Chip(label: Text('${e.key}: ${e.value}')))
                    .toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
