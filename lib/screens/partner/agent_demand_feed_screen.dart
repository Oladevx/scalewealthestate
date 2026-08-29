import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/providers/scalematch_provider.dart';
import 'package:scalewealthestate/widgets/breadcrumbs.dart';

class AgentDemandFeedScreen extends ConsumerStatefulWidget {
  const AgentDemandFeedScreen({super.key});

  @override
  ConsumerState<AgentDemandFeedScreen> createState() => _AgentDemandFeedScreenState();
}

class _AgentDemandFeedScreenState extends ConsumerState<AgentDemandFeedScreen> {
  String _selectedPropertyTypeFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final matchState = ref.watch(scaleMatchProvider);
    final authProfile = ref.watch(authProvider).profile;
    final currency = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0);

    // Filter requests
    final filteredRequests = matchState.requests.where((r) {
      if (_selectedPropertyTypeFilter == 'all') return true;
      return r.propertyType == _selectedPropertyTypeFilter;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Tenant Demand & Matchmaker Feed',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: AppColors.surface,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        actions: [
          IconButton(
            tooltip: 'Refresh Feed',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.read(scaleMatchProvider.notifier).loadRequests(),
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

            // Agent Revenue Opportunity Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          '⚡ LIVE TENANT PIPELINE',
                          style: TextStyle(
                            color: Color(0xFF34D399),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Logged in as: ${authProfile?.fullName ?? 'Agent'}',
                        style: const TextStyle(color: Colors.white60, fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Pre-Qualified Tenants with Ready Budgets',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Browse verified tenant search demands below. If you hold a Direct Landlord or Caretaker mandate matching their budget and must-haves, submit your video tour proposal to close the deal.',
                    style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Top KPI Row
            Row(
              children: [
                Expanded(
                  child: _buildKpiCard(
                    title: 'Active Demands',
                    value: '${matchState.requests.length}',
                    icon: Icons.radar_rounded,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildKpiCard(
                    title: 'Urgent Move-Ins',
                    value: '${matchState.requests.where((r) => r.moveInTimeline == 'immediate').length}',
                    icon: Icons.bolt_rounded,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildKpiCard(
                    title: 'Avg. Budget',
                    value: '₦2.85M/yr',
                    icon: Icons.monetization_on_outlined,
                    color: const Color(0xFF047857),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),

            // Filter Tabs
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildTypeFilterChip('All Demands', 'all'),
                  const SizedBox(width: 8),
                  _buildTypeFilterChip('2-Bed Flats', 'flat_2bed'),
                  const SizedBox(width: 8),
                  _buildTypeFilterChip('1-Bed Mini Flats', 'mini_flat_1bed'),
                  const SizedBox(width: 8),
                  _buildTypeFilterChip('Self-Contain', 'self_contain'),
                  const SizedBox(width: 8),
                  _buildTypeFilterChip('3-Bed Flats', 'flat_3bed'),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Demands List
            if (filteredRequests.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Center(
                  child: Text('No tenant demands matching this filter.', style: TextStyle(color: AppColors.textSecondary)),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filteredRequests.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final req = filteredRequests[index];
                  return _buildAgentDemandCard(context, req, authProfile, currency);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiCard({required String title, required String value, required IconData icon, required Color color}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.textPrimary)),
              Text(title, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTypeFilterChip(String label, String value) {
    final isSel = _selectedPropertyTypeFilter == value;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 12, fontWeight: isSel ? FontWeight.bold : FontWeight.normal)),
      selected: isSel,
      selectedColor: AppColors.primary.withValues(alpha: 0.15),
      onSelected: (_) => setState(() => _selectedPropertyTypeFilter = value),
    );
  }

  Widget _buildAgentDemandCard(BuildContext context, HouseRequest req, Profile? authProfile, NumberFormat currency) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Property Type & Budget
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      req.propertyTypeLabel,
                      style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      req.moveInLabel,
                      style: const TextStyle(color: Colors.orange, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              Text(
                req.formattedBudgetRange,
                style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF047857)),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Seeker Name & Locations
          Text(
            'Target Areas: ${req.targetLocations.join(' • ')}',
            style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            'Seeker: ${req.seekerName} • Posted ${DateFormat('MMM d, h:mm a').format(req.createdAt)}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),

          // Must Have Amenities
          if (req.mustHaveAmenities.isNotEmpty) ...[
            const Text('Non-Negotiable Requirements:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: req.mustHaveAmenities.map((a) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Text('✓ $a', style: const TextStyle(fontSize: 11, color: Color(0xFF334155))),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],

          // Footer: Proposals count & Submit button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${req.matches.length} proposals submitted',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF047857),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.send_rounded, size: 16),
                label: const Text('Propose Matching Unit', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                onPressed: () => _showSubmitProposalModal(context, req, authProfile),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showSubmitProposalModal(BuildContext context, HouseRequest req, Profile? authProfile) {
    final titleController = TextEditingController(text: 'Executive ${req.propertyTypeLabel}');
    final locationController = TextEditingController(text: req.targetLocations.isNotEmpty ? req.targetLocations.first : 'Lagos');
    final rentController = TextEditingController(text: '${req.budgetMax.toInt()}');
    final cautionController = TextEditingController(text: '${(req.budgetMax * 0.1).toInt()}');
    final videoUrlController = TextEditingController(text: 'https://assets.mixkit.co/videos/preview/mixkit-modern-apartment-living-room-41315-large.mp4');
    final pitchController = TextEditingController(text: 'Direct mandate with key. Matches all requested amenities.');
    MandateType selectedMandate = MandateType.directLandlord;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final rent = double.tryParse(rentController.text) ?? 0.0;
          final caution = double.tryParse(cautionController.text) ?? 0.0;
          final legal = rent * 0.10;
          final agency = rent * 0.10;
          final totalPackage = rent + caution + legal + agency;
          final cur = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0);

          return Container(
            height: MediaQuery.of(context).size.height * 0.9,
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.add_business_rounded, color: Color(0xFF047857), size: 24),
                        const SizedBox(width: 10),
                        Text(
                          'SUBMIT PROPERTY PROPOSAL',
                          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                        ),
                      ],
                    ),
                    IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                const Divider(height: 20),

                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Demand overview banner
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFCBD5E1)),
                          ),
                          child: Text(
                            'Matching Request: ${req.seekerName} (${req.propertyTypeLabel}) • Budget: ${req.formattedBudgetRange}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Property Title & Location
                        const Text('Property Title & Neighborhood:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        const SizedBox(height: 8),
                        TextField(
                          controller: titleController,
                          decoration: const InputDecoration(labelText: 'Listing Title', border: OutlineInputBorder()),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: locationController,
                          decoration: const InputDecoration(labelText: 'Exact Neighborhood / Street', border: OutlineInputBorder()),
                        ),
                        const SizedBox(height: 16),

                        // Mandate Transparency Selector
                        const Text('Your Mandate Authorization Level:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<MandateType>(
                          initialValue: selectedMandate,
                          decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
                          items: MandateType.values.map((m) {
                            return DropdownMenuItem(
                              value: m,
                              child: Text('🟢 ${m.label} (${m.description})', style: const TextStyle(fontSize: 12)),
                            );
                          }).toList(),
                          onChanged: (val) => setModalState(() => selectedMandate = val!),
                        ),
                        const SizedBox(height: 16),

                        // Financials Breakdown
                        const Text('Move-In Package Breakdown (₦):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: rentController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: 'Annual Rent (₦)', border: OutlineInputBorder()),
                                onChanged: (_) => setModalState(() {}),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: cautionController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: 'Caution Deposit (₦)', border: OutlineInputBorder()),
                                onChanged: (_) => setModalState(() {}),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Computed package card
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF047857).withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFF10B981)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Total Move-In Package to Tenant:', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                  Text(
                                    cur.format(totalPackage),
                                    style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF047857)),
                                  ),
                                ],
                              ),
                              Text(
                                'Legal: ${cur.format(legal)}\nAgency: ${cur.format(agency)}',
                                textAlign: TextAlign.right,
                                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // 60-Second Video Walkthrough URL
                        const Text('60-Second Unedited Video Tour Link:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        const SizedBox(height: 4),
                        const Text('Raw video showing water running, prepaid meter, and rooms.', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: videoUrlController,
                          decoration: const InputDecoration(
                            labelText: 'Video URL (Drive / YouTube / Cloudinary)',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.videocam_rounded),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Agent Pitch
                        const Text('Agent Pitch & Viewing Availability:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: pitchController,
                          maxLines: 2,
                          decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'State key availability and compound advantages...'),
                        ),
                        const SizedBox(height: 24),

                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF047857),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.verified_rounded),
                            label: const Text('Submit Proposal with Video Tour', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                            onPressed: () async {
                              Navigator.pop(ctx);
                              final ok = await ref.read(scaleMatchProvider.notifier).submitMatchProposal(
                                    requestId: req.id,
                                    agentId: authProfile?.id ?? 'agent-demo-id',
                                    propertyTitle: titleController.text,
                                    propertyLocation: locationController.text,
                                    annualRent: rent,
                                    cautionDeposit: caution,
                                    legalFee: legal,
                                    agencyFee: agency,
                                    totalPackage: totalPackage,
                                    mandateType: selectedMandate,
                                    videoTourUrl: videoUrlController.text,
                                    agentPitch: pitchController.text,
                                    amenitiesPresent: req.mustHaveAmenities,
                                  );

                              if (context.mounted && ok) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('⚡ Proposal submitted successfully! Tenant has been notified.'),
                                    backgroundColor: Color(0xFF047857),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
