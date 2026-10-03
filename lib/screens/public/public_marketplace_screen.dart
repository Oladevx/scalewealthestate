import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/core/enums/enums.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';

final publicMarketplacePropertiesProvider = FutureProvider.autoDispose<List<Property>>((ref) async {
  try {
    final response = await Supabase.instance.client
        .from('properties')
        .select()
        .eq('is_public_marketplace', true)
        .neq('status', 'archived')
        .order('created_at', ascending: false)
        .limit(60);

    return (response as List).map((json) => Property.fromJson(json)).toList();
  } catch (e) {
    debugPrint('Error loading marketplace properties: $e');
    return [];
  }
});

final publicCompaniesMapProvider = FutureProvider.autoDispose<Map<String, Company>>((ref) async {
  try {
    final response = await Supabase.instance.client
        .from('companies_public_view')
        .select();

    final map = <String, Company>{};
    for (final json in (response as List)) {
      final comp = Company.fromJson(json);
      map[comp.id] = comp;
    }
    return map;
  } catch (e) {
    debugPrint('Error loading companies for marketplace: $e');
    return {};
  }
});

class PublicMarketplaceScreen extends ConsumerStatefulWidget {
  const PublicMarketplaceScreen({super.key});

  @override
  ConsumerState<PublicMarketplaceScreen> createState() => _PublicMarketplaceScreenState();
}

class _PublicMarketplaceScreenState extends ConsumerState<PublicMarketplaceScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'all';
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openWhatsApp(Property property, Company? company) async {
    final phone = company?.phone?.replaceAll(RegExp(r'[^0-9]'), '') ?? '2348000000000';
    final currency = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0);
    final text = 'Hello ${company?.name ?? 'ScaleWealth Partner'}, I saw your listing "${property.title}" (${currency.format(property.price)}) on the ScaleWealth Marketplace and would like more details or to schedule a viewing.';
    final url = Uri.parse('https://api.whatsapp.com/send?phone=$phone&text=${Uri.encodeComponent(text)}');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final propertiesAsync = ref.watch(publicMarketplacePropertiesProvider);
    final companiesAsync = ref.watch(publicCompaniesMapProvider);
    final currencyFormat = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.apartment_rounded, color: AppColors.accent, size: 22),
            ),
            const SizedBox(width: 10),
            Text(
              'ScaleWealth',
              style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18, color: const Color(0xFF0F172A)),
            ),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text('MARKETPLACE', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF047857))),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.radar_rounded, size: 16, color: AppColors.accent),
            label: const Text('Find House', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.accent)),
            onPressed: () => context.go('/scalematch/requests'),
          ),
          const SizedBox(width: 4),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F172A),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              final authState = ref.read(authProvider);
              if (authState.isAuthenticated && authState.profile != null) {
                switch (authState.profile!.role) {
                  case UserRole.admin:
                    context.go('/admin/dashboard');
                    break;
                  case UserRole.manager:
                    context.go('/manager/dashboard');
                    break;
                  case UserRole.marketer:
                    context.go('/marketer/dashboard');
                    break;
                  case UserRole.partner:
                    context.go('/partner/dashboard');
                    break;
                  case UserRole.platformAdmin:
                    context.go('/platform/dashboard');
                    break;
                  case UserRole.buyer:
                    context.go('/buyer/browse');
                    break;
                }
              } else {
                context.go('/login');
              }
            },
            child: Text(
              ref.watch(authProvider).isAuthenticated ? 'My Dashboard' : 'Agent Portal Login',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Hero Banner ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF38BDF8).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.4)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.verified_rounded, color: Color(0xFF38BDF8), size: 14),
                        SizedBox(width: 6),
                        Text(
                          'Verified Agency & Landlord Mandates',
                          style: TextStyle(color: Color(0xFF38BDF8), fontSize: 11.5, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Explore Real Estate Across Nigeria',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Browse verified land, luxury homes, and rental apartments directly from verified agencies.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 13.5),
                  ),
                  const SizedBox(height: 24),

                  // Search Bar
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.search_rounded, color: Color(0xFF64748B)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              decoration: const InputDecoration(
                                hintText: 'Search by estate, city (Lekki, Epe, Abuja)...',
                                hintStyle: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                                border: InputBorder.none,
                              ),
                              onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
                            ),
                          ),
                          if (_searchQuery.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Category Filters ──
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              color: Colors.white,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    _buildCategoryChip('all', 'All Properties', Icons.apps_rounded),
                    const SizedBox(width: 8),
                    _buildCategoryChip('house', 'Houses & Duplexes', Icons.home_rounded),
                    const SizedBox(width: 8),
                    _buildCategoryChip('land', 'Lands & Plots', Icons.landscape_rounded),
                    const SizedBox(width: 8),
                    _buildCategoryChip('commercial', 'Commercial', Icons.storefront_rounded),
                  ],
                ),
              ),
            ),

            // ── Properties Feed ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: propertiesAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (err, stack) => Center(
                  child: Text('Error loading properties: $err'),
                ),
                data: (properties) {
                  final companiesMap = companiesAsync.value ?? {};

                  // Filter properties
                  final filtered = properties.where((p) {
                    if (_selectedCategory != 'all' && p.propertyType.value != _selectedCategory) {
                      return false;
                    }
                    if (_searchQuery.isNotEmpty) {
                      final matchTitle = p.title.toLowerCase().contains(_searchQuery);
                      final matchLoc = (p.location ?? '').toLowerCase().contains(_searchQuery);
                      if (!matchTitle && !matchLoc) return false;
                    }
                    return true;
                  }).toList();

                  if (filtered.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(40),
                      alignment: Alignment.center,
                      child: Column(
                        children: [
                          Icon(Icons.search_off_rounded, size: 56, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          const Text('No properties match your search criteria.', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 6),
                          const Text('Try adjusting your keywords or browse all categories.', style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    );
                  }

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth > 800;
                      return GridView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: isWide ? 3 : 1,
                          crossAxisSpacing: 18,
                          mainAxisSpacing: 18,
                          childAspectRatio: isWide ? 0.78 : 0.85,
                        ),
                        itemBuilder: (context, index) {
                          final p = filtered[index];
                          final company = companiesMap[p.companyId];

                          return Card(
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: Colors.grey.shade200),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Image with badge
                                Stack(
                                  children: [
                                    Container(
                                      height: 180,
                                      width: double.infinity,
                                      color: Colors.grey.shade200,
                                      child: p.images.isNotEmpty
                                          ? Image.network(
                                              p.images.first,
                                              fit: BoxFit.cover,
                                              errorBuilder: (ctx, err, stack) => const Icon(Icons.broken_image, size: 40, color: Colors.grey),
                                            )
                                          : const Icon(Icons.apartment_rounded, size: 48, color: Colors.grey),
                                    ),
                                    Positioned(
                                      top: 10,
                                      left: 10,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.black87,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          p.propertyType.value.toUpperCase(),
                                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 10,
                                      right: 10,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF047857),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: const Text(
                                          'VERIFIED TITLE',
                                          style: TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                // Card Content
                                Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      // Agency Header & Showroom Link
                                      InkWell(
                                        onTap: () {
                                          if (company?.slug != null) {
                                            context.go('/agency/${company!.slug}');
                                          } else if (company != null) {
                                            context.go('/agency/${company.id}');
                                          }
                                        },
                                        child: Row(
                                          children: [
                                            CircleAvatar(
                                              radius: 12,
                                              backgroundColor: AppColors.accent.withValues(alpha: 0.15),
                                              backgroundImage: company?.logoUrl != null ? NetworkImage(company!.logoUrl!) : null,
                                              child: company?.logoUrl == null
                                                  ? Text(
                                                      (company?.name ?? 'SW').substring(0, 1).toUpperCase(),
                                                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.accent),
                                                    )
                                                  : null,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Row(
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      company?.name ?? 'Verified Agency',
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0284C7)),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  const Icon(Icons.verified, size: 13, color: Color(0xFF0284C7)),
                                                ],
                                              ),
                                            ),
                                            const Icon(Icons.arrow_forward_ios_rounded, size: 10, color: Colors.grey),
                                          ],
                                        ),
                                      ),
                                      const Divider(height: 16),

                                      // Price
                                      Text(
                                        currencyFormat.format(p.price),
                                        style: GoogleFonts.outfit(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 4),

                                      // Title
                                      Text(
                                        p.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                      ),
                                      const SizedBox(height: 4),

                                      // Location
                                      Row(
                                        children: [
                                          const Icon(Icons.location_on_outlined, size: 13, color: Colors.grey),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              p.location ?? 'Nigeria',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 14),

                                      // Action Buttons
                                      Row(
                                        children: [
                                          Expanded(
                                            child: OutlinedButton(
                                              style: OutlinedButton.styleFrom(
                                                padding: const EdgeInsets.symmetric(vertical: 10),
                                                side: BorderSide(color: Colors.grey.shade300),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                              ),
                                              onPressed: () => context.go('/properties/${p.id}'),
                                              child: const Text('Details', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: const Color(0xFF25D366),
                                              foregroundColor: Colors.white,
                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                              elevation: 0,
                                            ),
                                            icon: const Icon(Icons.chat_bubble_rounded, size: 14),
                                            label: const Text('WhatsApp', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                            onPressed: () => _openWhatsApp(p, company),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChip(String id, String label, IconData icon) {
    final isSelected = _selectedCategory == id;
    return FilterChip(
      selected: isSelected,
      showCheckmark: false,
      avatar: Icon(icon, size: 14, color: isSelected ? Colors.white : const Color(0xFF475569)),
      label: Text(label),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        color: isSelected ? Colors.white : const Color(0xFF334155),
      ),
      backgroundColor: Colors.white,
      selectedColor: const Color(0xFF0F172A),
      side: BorderSide(color: isSelected ? const Color(0xFF0F172A) : Colors.grey.shade300),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      onSelected: (_) => setState(() => _selectedCategory = id),
    );
  }
}
