import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/services/supabase_service.dart';
import 'package:scalewealthestate/widgets/breadcrumbs.dart';
import 'package:scalewealthestate/widgets/empty_state.dart';

class MessageTemplatesScreen extends ConsumerStatefulWidget {
  const MessageTemplatesScreen({super.key});

  @override
  ConsumerState<MessageTemplatesScreen> createState() => _MessageTemplatesScreenState();
}

class _MessageTemplatesScreenState extends ConsumerState<MessageTemplatesScreen> {
  final List<MessageTemplate> _templates = [];
  bool _isLoading = true;

  final List<String> _availableVariables = [
    'buyer_name',
    'property_title',
    'scheduled_date',
    'scheduled_time',
    'agent_name',
    'company_name',
  ];

  @override
  void initState() {
    super.initState();
    _loadTemplates();
  }

  Future<void> _loadTemplates() async {
    final companyId = ref.read(authProvider).profile?.companyId;
    if (companyId == null) return;

    setState(() => _isLoading = true);
    try {
      final supabase = ref.read(supabaseServiceProvider);
      final raw = await supabase.getAll('message_templates', companyId: companyId);
      setState(() {
        _templates.clear();
        _templates.addAll(raw.map((json) => MessageTemplate.fromJson(json)));
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _showCreateEditModal([MessageTemplate? template]) {
    final nameController = TextEditingController(text: template?.name ?? '');
    final bodyController = TextEditingController(text: template?.body ?? '');
    String channel = template?.channel ?? 'whatsapp';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          void insertVariable(String varName) {
            final text = bodyController.text;
            final selection = bodyController.selection;
            final newText = text.replaceRange(
              selection.start >= 0 ? selection.start : text.length,
              selection.end >= 0 ? selection.end : text.length,
              '{$varName}',
            );
            bodyController.text = newText;
          }

          return AlertDialog(
            title: Text(
              template == null ? 'Create Message Template' : 'Edit Template',
              style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Template Name', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: channel,
                    decoration: const InputDecoration(labelText: 'Channel', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'whatsapp', child: Text('WhatsApp')),
                      DropdownMenuItem(value: 'sms', child: Text('SMS')),
                      DropdownMenuItem(value: 'email', child: Text('Email')),
                    ],
                    onChanged: (val) => setDialogState(() => channel = val ?? 'whatsapp'),
                  ),
                  const SizedBox(height: 16),
                  const Text('Insert Variable:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _availableVariables.map((v) {
                      return ActionChip(
                        label: Text('{$v}', style: const TextStyle(fontSize: 11)),
                        backgroundColor: AppColors.surfaceVariant,
                        onPressed: () => insertVariable(v),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: bodyController,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Message Body',
                      hintText: 'e.g. Hello {buyer_name}, your site visit for {property_title} is confirmed.',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: Colors.white),
                onPressed: () async {
                  final name = nameController.text.trim();
                  final body = bodyController.text.trim();
                  if (name.isEmpty || body.isEmpty) return;

                  final companyId = ref.read(authProvider).profile?.companyId;
                  if (companyId == null) return;

                  Navigator.pop(ctx);
                  final supabase = ref.read(supabaseServiceProvider);

                  final payload = {
                    'company_id': companyId,
                    'name': name,
                    'channel': channel,
                    'body': body,
                    'variables': _availableVariables.where((v) => body.contains('{$v}')).toList(),
                  };

                  if (template == null) {
                    await supabase.insert('message_templates', payload);
                  } else {
                    await supabase.update('message_templates', template.id, payload);
                  }
                  await _loadTemplates();
                },
                child: const Text('Save Template'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Message Templates Library', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.surface,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showCreateEditModal(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Breadcrumbs(),
            const SizedBox(height: 12),

            if (_isLoading)
              const Center(child: CircularProgressIndicator(color: AppColors.accent))
            else if (_templates.isEmpty)
              EmptyState(
                icon: Icons.mark_email_read_outlined,
                title: 'No Message Templates Yet',
                description: 'Create standardized WhatsApp, SMS, and Email templates with auto-filling variables.',
                actionLabel: 'Create Template',
                onActionPressed: () => _showCreateEditModal(),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _templates.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final t = _templates[index];
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(t.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(t.channel.toUpperCase(), style: const TextStyle(color: AppColors.accent, fontSize: 10, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(t.body, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Wrap(
                              spacing: 4,
                              children: t.variables.map((v) => Chip(
                                label: Text('{$v}', style: const TextStyle(fontSize: 9)),
                                padding: EdgeInsets.zero,
                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              )).toList(),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              onPressed: () => _showCreateEditModal(t),
                            ),
                          ],
                        ),
                      ],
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
