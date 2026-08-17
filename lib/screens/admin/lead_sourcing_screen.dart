import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scalewealthestate/config/supabase_config.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/services/supabase_service.dart';

class _Prospect {
  final String id;
  final String name;
  final String? phone;
  final String? email;
  final String? website;
  final String? address;
  final String source;
  final String? sourceUrl;
  final bool approved;

  const _Prospect({
    required this.id,
    required this.name,
    this.phone,
    this.email,
    this.website,
    this.address,
    required this.source,
    this.sourceUrl,
    required this.approved,
  });

  factory _Prospect.fromJson(Map<String, dynamic> json) {
    return _Prospect(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Unknown',
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      website: json['website'] as String?,
      address: json['address'] as String?,
      source: json['source'] as String? ?? 'web',
      sourceUrl: json['source_url'] as String?,
      approved: (json['status'] as String?) == 'approved',
    );
  }
}

/// Lead Sourcing: Google Places search + public web page extraction.
/// Results land in a review queue; approve to move into the Leads Pipeline.
class LeadSourcingScreen extends ConsumerStatefulWidget {
  const LeadSourcingScreen({super.key});

  @override
  ConsumerState<LeadSourcingScreen> createState() => _LeadSourcingScreenState();
}

class _LeadSourcingScreenState extends ConsumerState<LeadSourcingScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  final _queryController = TextEditingController();
  final _locationController = TextEditingController();
  final _urlsController = TextEditingController();
  int _maxResults = 10;

  bool _running = false;
  bool _loadingQueue = false;
  List<_Prospect> _queue = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadQueue();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _queryController.dispose();
    _locationController.dispose();
    _urlsController.dispose();
    super.dispose();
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

  Future<void> _loadQueue() async {
    final profile = ref.read(authProvider).profile;
    if (profile?.companyId == null) return;
    setState(() => _loadingQueue = true);
    try {
      final service = ref.read(supabaseServiceProvider);
      final rows = await service.getAll('prospects', companyId: profile!.companyId);
      // getAll returns rows; filter statuses client-side to keep it simple
      final merged = rows
          .where((r) {
            final s = r['status'] as String?;
            return s == 'pending' || s == 'approved';
          })
          .toList()
          .cast<Map<String, dynamic>>();
      merged.sort((a, b) {
        final ta = DateTime.tryParse(a['created_at'] as String? ?? '');
        final tb = DateTime.tryParse(b['created_at'] as String? ?? '');
        return (tb ?? DateTime.fromMillisecondsSinceEpoch(0))
            .compareTo(ta ?? DateTime.fromMillisecondsSinceEpoch(0));
      });
      setState(() => _queue = merged.map(_Prospect.fromJson).toList());
    } catch (e) {
      debugPrint('Load prospects failed: $e');
    } finally {
      if (mounted) setState(() => _loadingQueue = false);
    }
  }

  Future<void> _invokeScraper(Map<String, dynamic> payload, String successPrefix) async {
    setState(() => _running = true);
    try {
      final resp = await SupabaseConfig.client.functions.invoke('lead-scraper', body: payload);
      final data = resp.data as Map<String, dynamic>?;
      final ok = data?['success'] == true;
      _showSnack(
        ok ? '${data?['message'] ?? successPrefix}' : '${data?['message'] ?? 'Sourcing failed.'}',
        isError: !ok,
      );
      if (ok) {
        _queryController.clear();
        _urlsController.clear();
        await _loadQueue();
      }
    } catch (e) {
      _showSnack('Sourcing failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  Future<void> _handleGoogleSearch() async {
    final query = _queryController.text.trim();
    if (query.isEmpty) {
      _showSnack('Enter what to search for (e.g. "property development company").', isError: true);
      return;
    }
    await _invokeScraper({
      'action': 'google',
      'query': query,
      'location': _locationController.text.trim(),
      'max': _maxResults,
    }, 'Google search queued.');
  }

  Future<void> _handleUrlExtract() async {
    final urls = _urlsController.text
        .split('\n')
        .map((u) => u.trim())
        .where((u) => u.isNotEmpty)
        .toList();
    if (urls.isEmpty) {
      _showSnack('Paste one or more page URLs first.', isError: true);
      return;
    }
    await _invokeScraper({'action': 'urls', 'urls': urls}, 'URL extraction queued.');
  }

  Future<void> _handleApprove(_Prospect p) async {
    try {
      final service = ref.read(supabaseServiceProvider);
      final leadId = await service.rpc<dynamic>('approve_prospect', {
        'p_prospect_id': p.id,
      });
      _showSnack('Approved — now in your Leads Pipeline (id: $leadId).');
      await _loadQueue();
    } catch (e) {
      _showSnack('Approve failed: $e', isError: true);
    }
  }

  Future<void> _handleReject(_Prospect p) async {
    try {
      final service = ref.read(supabaseServiceProvider);
      await service.delete('prospects', p.id);
      _showSnack('Prospect removed.');
      await _loadQueue();
    } catch (e) {
      _showSnack('Delete failed: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
          'Lead Sourcing',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.security_rounded, color: AppColors.accent, size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Found contacts land in the review queue below — approve to add to your Leads Pipeline. Only publicly published business information is sourced.',
                        style: TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            TabBar(
              controller: _tabController,
              labelColor: AppColors.accent,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.accent,
              tabs: const [
                Tab(text: 'Sourcing Tools'),
                Tab(text: 'Review Queue'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildSourcingTab(theme),
                  _buildQueueTab(theme),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSourcingTab(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Google Places (recommended)',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          const Text(
            'Official licensed API — finds agencies, agents and developers near a location with their phone & website.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _queryController,
            textInputAction: TextInputAction.next,
            decoration: _inputDecoration('Search for', 'e.g. property development company', Icons.search_rounded),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _locationController,
            textInputAction: TextInputAction.done,
            decoration: _inputDecoration('Location (optional)', 'e.g. Lekki, Lagos', Icons.location_on_outlined),
            onFieldSubmitted: (_) => _handleGoogleSearch(),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text('Max results: $_maxResults',
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
              ),
              Expanded(
                child: Slider(
                  min: 1,
                  max: 20,
                  divisions: 19,
                  value: _maxResults.toDouble(),
                  activeColor: AppColors.accent,
                  label: '$_maxResults',
                  onChanged: (v) => setState(() => _maxResults = v.round()),
                ),
              ),
            ],
          ),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _running ? null : _handleGoogleSearch,
              icon: _running
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.travel_explore_rounded, size: 20),
              label: const Text('Search & Queue Prospects'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.textOnAccent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(height: 28),
          const Divider(color: AppColors.border),
          const SizedBox(height: 28),
          Text('Public Web Pages (URL mode)',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          const Text(
            'Paste up to 10 URLs of pages that publicly publish agency/company contact details (phones, emails). Extracted automatically.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _urlsController,
            maxLines: 6,
            keyboardType: TextInputType.url,
            decoration: _inputDecoration(
              'One URL per line',
              'https://example-agency.com/contact',
              Icons.link_rounded,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _running ? null : _handleUrlExtract,
              icon: _running
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.pageview_rounded, size: 20),
              label: const Text('Extract from Pages & Queue'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.accent,
                side: const BorderSide(color: AppColors.accent),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQueueTab(ThemeData theme) {
    if (_loadingQueue) {
      return const Center(child: CircularProgressIndicator(color: AppColors.accent));
    }
    if (_queue.isEmpty) {
      return const Center(
        child: Text('Queue is empty. Use the sourcing tools to find prospects.',
            style: TextStyle(color: AppColors.textSecondary)),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadQueue,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _queue.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final p = _queue[index];
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: p.approved ? AppColors.success.withValues(alpha: 0.5) : AppColors.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        p.name,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: p.approved
                            ? AppColors.success.withValues(alpha: 0.15)
                            : AppColors.accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        p.approved ? 'APPROVED' : p.source.toUpperCase(),
                        style: TextStyle(
                          color: p.approved ? AppColors.success : AppColors.accent,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (p.phone != null && p.phone!.isNotEmpty)
                  _infoRow(Icons.phone_outlined, p.phone!),
                if (p.email != null && p.email!.isNotEmpty)
                  _infoRow(Icons.email_outlined, p.email!),
                if (p.address != null && p.address!.isNotEmpty)
                  _infoRow(Icons.location_on_outlined, p.address!),
                if (p.website != null && p.website!.isNotEmpty)
                  _infoRow(Icons.language_rounded, p.website!),
                if (p.sourceUrl != null && p.sourceUrl!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      p.sourceUrl!,
                      style: const TextStyle(fontSize: 10, color: AppColors.textTertiary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                if (!p.approved) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _handleReject(p),
                          icon: const Icon(Icons.delete_outline, size: 16),
                          label: const Text('Discard',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: BorderSide(color: AppColors.error.withValues(alpha: 0.4)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _handleApprove(p),
                          icon: const Icon(Icons.check_rounded, size: 16),
                          label: const Text('Approve to Leads',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: AppColors.textTertiary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label, String hint, IconData icon) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: AppColors.textTertiary, size: 20),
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