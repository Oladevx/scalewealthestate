import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/providers/scalematch_provider.dart';
import 'package:scalewealthestate/widgets/breadcrumbs.dart';
import 'package:scalewealthestate/widgets/escrow_viewing_modal.dart';

class HouseHunterRequestScreen extends ConsumerStatefulWidget {
  const HouseHunterRequestScreen({super.key});

  @override
  ConsumerState<HouseHunterRequestScreen> createState() => _HouseHunterRequestScreenState();
}

class _HouseHunterRequestScreenState extends ConsumerState<HouseHunterRequestScreen> {
  String _selectedFilter = 'all'; // 'all', 'open', 'matched'

  @override
  Widget build(BuildContext context) {
    final matchState = ref.watch(scaleMatchProvider);
    final authProfile = ref.watch(authProvider).profile;
    final currency = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'ScaleMatch — Reverse Rental Finder',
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

            // Hero Banner: Stop Extortion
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
                border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.3)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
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
                          '🛡️ ZERO-SCAM RENTAL GUARANTEE',
                          style: TextStyle(
                            color: Color(0xFF34D399),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        'No More Fake Agent Fees',
                        style: TextStyle(color: Colors.white60, fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Stop Wasting Money on Multiple Agent Fees',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Post your exact budget & must-haves (Prepaid meter, clean water, gated security). Verified direct-mandate agents submit 60-second video walkthroughs directly to you.',
                    style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: () => _showCreateRequestModal(context, authProfile),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.add_home_work_rounded, size: 20),
                    label: const Text(
                      'Post House Demand (Get Matched)',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Active Requests Header & Filter
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'House Seeker Demand Pipeline',
                      style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    Text(
                      '${matchState.requests.length} active demand profiles in your area',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                Row(
                  children: [
                    _buildFilterChip('All Requests', 'all'),
                    const SizedBox(width: 8),
                    _buildFilterChip('Matches Received', 'matched'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (matchState.isLoading)
              const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
            else if (matchState.requests.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.home_outlined, size: 48, color: AppColors.textTertiary),
                    const SizedBox(height: 12),
                    const Text('No House Search Requests Yet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 6),
                    const Text('Be the first to post your rental requirements and get direct agent proposals.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => _showCreateRequestModal(context, authProfile),
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
                      child: const Text('Post Your Request Now'),
                    ),
                  ],
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: matchState.requests.length,
                separatorBuilder: (_, __) => const SizedBox(height: 20),
                itemBuilder: (context, index) {
                  final req = matchState.requests[index];
                  return _buildRequestCard(context, req, currency);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
      selected: isSelected,
      onSelected: (_) => setState(() => _selectedFilter = value),
      selectedColor: AppColors.primary.withValues(alpha: 0.15),
    );
  }

  Widget _buildRequestCard(BuildContext context, HouseRequest req, NumberFormat currency) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Badges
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

          // Seeker Name & Target Locations
          Text(
            'Seeker: ${req.seekerName}',
            style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  req.targetLocations.join(', '),
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Must-Have Amenities Chips
          if (req.mustHaveAmenities.isNotEmpty) ...[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: req.mustHaveAmenities.map((amenity) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Text(
                    '✓ $amenity',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF334155), fontWeight: FontWeight.w500),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],

          // Matches Section
          if (req.matches.isNotEmpty) ...[
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Verified Agent Proposals (${req.matches.length})',
                  style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('Direct Mandates', style: TextStyle(color: Color(0xFF047857), fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 12),

            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: req.matches.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, mIdx) {
                final match = req.matches[mIdx];
                return _buildMatchProposalCard(context, req, match, currency);
              },
            ),
          ] else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.radar_rounded, size: 18, color: AppColors.primary),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Matching with certified local agents... Video walkthroughs will appear here.',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMatchProposalCard(BuildContext context, HouseRequest req, HouseMatch match, NumberFormat currency) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Mandate Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: match.mandateType.badgeColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '🟢 ${match.mandateType.label}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: match.mandateType.badgeColor,
                  ),
                ),
              ),
              Text(
                match.formattedRent,
                style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 8),

          Text(
            match.propertyTitle,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
          ),
          Text(
            '${match.propertyLocation} • Agent: ${match.agentName ?? 'Verified Agent'}',
            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),

          // Total Package Transparent Breakdown
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total Move-In Package:', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    Text(
                      match.formattedTotalPackage,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF047857)),
                    ),
                  ],
                ),
                Text(
                  '(Rent + Caution + Legal + Agency)',
                  style: const TextStyle(fontSize: 10, color: AppColors.textTertiary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Video Walkthrough & Escrow Viewing Actions
          Row(
            children: [
              if (match.videoTourUrl != null)
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                    icon: const Icon(Icons.play_circle_fill_rounded, size: 18),
                    label: const Text('Watch 60s Video Tour', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    onPressed: () => _openVideoDialog(context, match.videoTourUrl!),
                  ),
                ),
              if (match.videoTourUrl != null) const SizedBox(width: 8),

              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF047857),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  icon: const Icon(Icons.shield_rounded, size: 16),
                  label: const Text('Book Viewing (₦2.5k Escrow)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) => EscrowViewingModal(
                        request: req,
                        match: match,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openVideoDialog(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.videocam_rounded, color: AppColors.primary),
            const SizedBox(width: 8),
            Text('60-Second Unedited Video Tour', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This verified video shows the street entrance, running tap water, prepaid meter, and exact room conditions.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            Container(
              height: 180,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(
                child: Icon(Icons.play_circle_filled_rounded, color: Colors.white70, size: 56),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
            icon: const Icon(Icons.open_in_new_rounded, size: 16),
            label: const Text('Open External Tour'),
            onPressed: () async {
              final uri = Uri.parse(url);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri);
              }
            },
          ),
        ],
      ),
    );
  }

  void _showCreateRequestModal(BuildContext context, Profile? authProfile) {
    final nameController = TextEditingController(text: authProfile?.fullName ?? '');
    final phoneController = TextEditingController(text: authProfile?.phone ?? '');
    final locationsController = TextEditingController(text: 'Gbagada, Yaba, Maryland');
    final notesController = TextEditingController();
    double budgetMax = 2500000;
    String propertyType = 'flat_2bed';
    String moveIn = 'within_30_days';
    final List<String> selectedAmenities = [
      'Dedicated Prepaid Meter',
      'Treated Borehole Water',
      'Fenced Compound & Security Gate',
    ];

    final availableAmenities = [
      'Dedicated Prepaid Meter',
      'Treated Borehole Water',
      'Fenced Compound & Security Gate',
      'Dedicated Parking Space',
      'Flood-Free Access Road',
      'No Live-in Landlord on Compound',
      'Ground / 1st Floor Only',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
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
                        const Icon(Icons.home_work_rounded, color: AppColors.primary, size: 24),
                        const SizedBox(width: 10),
                        Text(
                          'POST YOUR HOUSE HUNT DEMAND',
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
                        // Property Type
                        const Text('What type of apartment are you looking for?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: propertyType,
                          decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
                          items: const [
                            DropdownMenuItem(value: 'self_contain', child: Text('Self-Contain Room')),
                            DropdownMenuItem(value: 'mini_flat_1bed', child: Text('1-Bedroom Mini Flat')),
                            DropdownMenuItem(value: 'flat_2bed', child: Text('2-Bedroom Flat')),
                            DropdownMenuItem(value: 'flat_3bed', child: Text('3-Bedroom Flat')),
                            DropdownMenuItem(value: 'duplex_4bed', child: Text('4-Bedroom Duplex')),
                          ],
                          onChanged: (val) => setModalState(() => propertyType = val!),
                        ),
                        const SizedBox(height: 16),

                        // Locations
                        const Text('Preferred Neighborhoods (comma separated)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: locationsController,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            hintText: 'e.g. Gbagada, Yaba, Ikeja GRA, Surulere',
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Maximum Budget Slider
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Maximum Annual Rent Budget:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            Text(cur.format(budgetMax), style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: const Color(0xFF047857), fontSize: 15)),
                          ],
                        ),
                        Slider(
                          value: budgetMax,
                          min: 800000,
                          max: 10000000,
                          divisions: 46,
                          activeColor: AppColors.primary,
                          label: cur.format(budgetMax),
                          onChanged: (val) => setModalState(() => budgetMax = val),
                        ),
                        const SizedBox(height: 16),

                        // Non-Negotiable Amenities
                        const Text('Non-Negotiable Must-Haves:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        const SizedBox(height: 4),
                        const Text('Agents must verify these exist before proposing a house.', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                        const SizedBox(height: 8),

                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: availableAmenities.map((amenity) {
                            final isChecked = selectedAmenities.contains(amenity);
                            return FilterChip(
                              label: Text(amenity, style: TextStyle(fontSize: 12, color: isChecked ? AppColors.primary : AppColors.textPrimary)),
                              selected: isChecked,
                              selectedColor: AppColors.primary.withValues(alpha: 0.15),
                              onSelected: (selected) {
                                setModalState(() {
                                  if (selected) {
                                    selectedAmenities.add(amenity);
                                  } else {
                                    selectedAmenities.remove(amenity);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),

                        // Move-In Timeline
                        const Text('When do you plan to move in?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: moveIn,
                          decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
                          items: const [
                            DropdownMenuItem(value: 'immediate', child: Text('🔥 Urgent (Immediate Move-In)')),
                            DropdownMenuItem(value: 'within_14_days', child: Text('⚡ Within 14 Days')),
                            DropdownMenuItem(value: 'within_30_days', child: Text('📅 Within 30 Days')),
                            DropdownMenuItem(value: 'exploring', child: Text('Exploring Options')),
                          ],
                          onChanged: (val) => setModalState(() => moveIn = val!),
                        ),
                        const SizedBox(height: 16),

                        // Contact Details
                        const Text('Your Contact Info (Kept Private until Viewing)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: nameController,
                                decoration: const InputDecoration(labelText: 'Full Name', border: OutlineInputBorder()),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: phoneController,
                                decoration: const InputDecoration(labelText: 'Phone (WhatsApp)', border: OutlineInputBorder()),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accent,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.radar_rounded),
                            label: const Text('Post Demand & Match with Agents', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            onPressed: () async {
                              final locations = locationsController.text
                                  .split(',')
                                  .map((s) => s.trim())
                                  .where((s) => s.isNotEmpty)
                                  .toList();

                              Navigator.pop(ctx);
                              final ok = await ref.read(scaleMatchProvider.notifier).createRequest(
                                    seekerName: nameController.text.isNotEmpty ? nameController.text : 'House Hunter',
                                    seekerPhone: phoneController.text,
                                    propertyType: propertyType,
                                    targetLocations: locations.isNotEmpty ? locations : ['Gbagada', 'Yaba'],
                                    budgetMin: budgetMax * 0.7,
                                    budgetMax: budgetMax,
                                    mustHaveAmenities: selectedAmenities,
                                    moveInTimeline: moveIn,
                                  );

                              if (context.mounted && ok) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('🎯 Demand profile published! Matching agents are being notified.'),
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
