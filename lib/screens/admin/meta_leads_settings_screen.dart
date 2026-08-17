import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scalewealthestate/config/supabase_config.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/models/company.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/providers/company_provider.dart';
import 'package:scalewealthestate/services/supabase_service.dart';

/// Admin configuration for Meta (Facebook/Instagram) Lead Ads.
class MetaLeadsSettingsScreen extends ConsumerStatefulWidget {
  const MetaLeadsSettingsScreen({super.key});

  @override
  ConsumerState<MetaLeadsSettingsScreen> createState() => _MetaLeadsSettingsScreenState();
}

class _MetaLeadsSettingsScreenState extends ConsumerState<MetaLeadsSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pageIdController = TextEditingController();
  final _appSecretController = TextEditingController();
  final _accessTokenController = TextEditingController();
  final _verifyTokenController = TextEditingController();

  bool _enabled = false;
  bool _initialized = false;
  bool _saving = false;
  bool _testing = false;

  String get _webhookUrl => '${SupabaseConfig.supabaseUrl}/functions/v1/meta-lead-webhook';

  @override
  void dispose() {
    _pageIdController.dispose();
    _appSecretController.dispose();
    _accessTokenController.dispose();
    _verifyTokenController.dispose();
    super.dispose();
  }

  void _fillFromCompany(Company company) {
    if (_initialized) return;
    _initialized = true;
    _enabled = company.metaLeadEnabled;
    _pageIdController.text = company.metaPageId ?? '';
    _appSecretController.text = company.metaAppSecret ?? '';
    _accessTokenController.text = company.metaPageAccessToken ?? '';
    _verifyTokenController.text = company.metaWebhookVerifyToken ?? '';
  }

  String _generateToken() {
    return '${DateTime.now().microsecondsSinceEpoch}_${Object().hashCode}'.replaceAll('-', '');
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.error : null,
      ),
    );
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final company = ref.read(companyProvider).company;
    if (company == null) {
      _showSnack('Company not loaded yet. Please retry.', isError: true);
      return;
    }

    setState(() => _saving = true);
    final ok = await ref.read(companyProvider.notifier).updateCompany(
          name: company.name,
          metaLeadEnabled: _enabled,
          metaPageId: _pageIdController.text.trim().isEmpty
              ? null
              : _pageIdController.text.trim(),
          metaAppSecret: _appSecretController.text.trim().isEmpty
              ? null
              : _appSecretController.text.trim(),
          metaPageAccessToken: _accessTokenController.text.trim().isEmpty
              ? null
              : _accessTokenController.text.trim(),
          metaWebhookVerifyToken: _verifyTokenController.text.trim().isEmpty
              ? null
              : _verifyTokenController.text.trim(),
        );
    setState(() => _saving = false);

    _showSnack(ok ? 'Meta Lead Ads settings saved.' : 'Failed to save settings.', isError: !ok);
  }

  Future<void> _handleTestLead() async {
    final company = ref.read(companyProvider).company;
    if (company == null) return;

    setState(() => _testing = true);
    try {
      final service = ref.read(supabaseServiceProvider);
      final leadId = await service.rpc<dynamic>('create_meta_lead', {
        'p_company_id': company.id,
        'p_buyer_name': 'Meta Test Lead',
        'p_buyer_phone': '+2348000000000',
        'p_buyer_email': 'meta-test@example.com',
        'p_meta_leadgen_id': 'test-webhook',
        'p_notes': 'Test lead from Meta Lead Ads settings (delete after verifying).',
      });
      _showSnack('Test lead created (id: $leadId). Check your Leads Pipeline.');
    } catch (e) {
      _showSnack('Test failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _copyToClipboard(String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    _showSnack('$label copied to clipboard.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final companyState = ref.watch(companyProvider);
    final authState = ref.watch(authProvider);
    final company = authState.company ?? companyState.company;

    if (company != null) _fillFromCompany(company);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Meta Lead Ads',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoCard(theme),
                const SizedBox(height: 20),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Accept Facebook/Instagram leads',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'New Instant Form submissions are auto-added to your Leads Pipeline.',
                    style: TextStyle(fontSize: 12),
                  ),
                  activeThumbColor: AppColors.accent,
                  value: _enabled,
                  onChanged: (v) => setState(() => _enabled = v),
                ),
                const SizedBox(height: 20),
                _buildSectionTitle(theme, 'Meta Credentials'),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _pageIdController,
                  keyboardType: TextInputType.text,
                  decoration: _inputDecoration('Facebook Page ID', 'e.g. 123456789012345', Icons.flag_outlined),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _appSecretController,
                  obscureText: true,
                  decoration: _inputDecoration('Meta App Secret', 'From your Meta app → Settings → Basic', Icons.key_outlined),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _accessTokenController,
                  obscureText: true,
                  decoration: _inputDecoration('Page Access Token', 'Page → Access Token (leads_retrieval)', Icons.vpn_key_outlined),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _verifyTokenController,
                  decoration: _inputDecoration(
                    'Webhook Verify Token',
                    'Paste into Meta webhook setup',
                    Icons.verified_outlined,
                    suffixIcon: IconButton(
                      tooltip: 'Generate new token',
                      icon: const Icon(Icons.refresh_rounded, color: AppColors.accent),
                      onPressed: () => setState(() => _verifyTokenController.text = _generateToken()),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _buildSectionTitle(theme, 'Your Webhook URL'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _webhookUrl,
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copy',
                        icon: const Icon(Icons.copy_rounded, size: 18, color: AppColors.accent),
                        onPressed: () => _copyToClipboard(_webhookUrl, 'Webhook URL'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _handleSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: AppColors.textOnAccent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 20, height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Save Settings', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: _testing ? null : _handleTestLead,
                    icon: _testing
                        ? const SizedBox(
                            width: 18, height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.science_outlined, size: 20),
                    label: const Text('Test Pipeline (insert test lead)'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.accent,
                      side: const BorderSide(color: AppColors.accent),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.dashboardHeaderGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.ads_click_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(
                'How it works',
                style: theme.textTheme.titleSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '1. Set your Meta credentials below and save.\n'
            '2. In Meta Business → App → Webhooks, subscribe to the "Leadgen" product using the Webhook URL and Verify Token shown here.\n'
            '3. Run ads with an Instant Form (Name, Phone, Email fields).\n'
            '4. Each submission becomes a lead in your pipeline automatically (source: facebook_ad), with dedup by phone.',
            style: const TextStyle(color: Colors.white, fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(ThemeData theme, String title) {
    return Text(
      title,
      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: AppColors.textPrimary),
    );
  }

  InputDecoration _inputDecoration(String label, String hint, IconData icon, {Widget? suffixIcon}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: AppColors.textTertiary, size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.border)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
      ),
    );
  }
}
