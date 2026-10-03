import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/models/models.dart';

final agencyShowroomCompanyProvider = FutureProvider.family.autoDispose<Company?, String>((ref, slugOrId) async {
  try {
    // 1. Try match by slug
    final responseBySlug = await Supabase.instance.client
        .from('companies_public_view')
        .select()
        .eq('slug', slugOrId)
        .maybeSingle();

    if (responseBySlug != null) {
      return Company.fromJson(responseBySlug);
    }

    // 2. Fallback match by id (UUID)
    final responseById = await Supabase.instance.client
        .from('companies_public_view')
        .select()
        .eq('id', slugOrId)
        .maybeSingle();

    if (responseById != null) {
      return Company.fromJson(responseById);
    }
    return null;
  } catch (e) {
    debugPrint('Error loading agency for showroom: $e');
    return null;
  }
});

final agencyShowroomPropertiesProvider = FutureProvider.family.autoDispose<List<Property>, String>((ref, companyId) async {
  try {
    final response = await Supabase.instance.client
        .from('properties')
        .select()
        .eq('company_id', companyId)
        .eq('is_public_marketplace', true)
        .neq('status', 'archived')
        .order('created_at', ascending: false);

    return (response as List).map((json) => Property.fromJson(json)).toList();
  } catch (e) {
    debugPrint('Error loading agency showroom properties: $e');
    return [];
  }
});

class AgencyShowroomScreen extends ConsumerWidget {
  final String slugOrId;

  const AgencyShowroomScreen({
    super.key,
    required this.slugOrId,
  });

  void _openAgencyWhatsApp(Company company) async {
    final phone = company.phone?.replaceAll(RegExp(r'[^0-9]'), '') ?? '2348000000000';
    final text = 'Hello ${company.name}, I am visiting your official property showroom and would like to inquire about your available listings.';
    final url = Uri.parse('https://api.whatsapp.com/send?phone=$phone&text=${Uri.encodeComponent(text)}');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  void _shareShowroom(BuildContext context, Company company) {
    final slug = company.slug ?? company.id;
    final url = 'https://scalewealthestate.web.app/#/agency/$slug';
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('📋 Showroom link copied: $url'),
        backgroundColor: const Color(0xFF047857),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final companyAsync = ref.watch(agencyShowroomCompanyProvider(slugOrId));
    final currencyFormat = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF0F172A)),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/marketplace');
            }
          },
        ),
        title: companyAsync.when(
          data: (comp) => Text(
            comp?.name ?? 'Agency Showroom',
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: const Color(0xFF0F172A)),
          ),
          loading: () => const Text('Loading Agency...'),
          error: (_, __) => const Text('Agency Showroom'),
        ),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.storefront_outlined, size: 16, color: AppColors.accent),
            label: const Text('All Agencies', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.accent)),
            onPressed: () => context.go('/marketplace'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: companyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error loading agency: $err')),
        data: (company) {
          if (company == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.business_outlined, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text('Agency Not Found', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () => context.go('/marketplace'),
                    child: const Text('Back to Marketplace'),
                  ),
                ],
              ),
            );
          }

          final propertiesAsync = ref.watch(agencyShowroomPropertiesProvider(company.id));

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Agency Header Showcase ──
                Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Agency Logo
                          CircleAvatar(
                            radius: 42,
                            backgroundColor: AppColors.accent.withValues(alpha: 0.12),
                            backgroundImage: company.logoUrl != null ? NetworkImage(company.logoUrl!) : null,
                            child: company.logoUrl == null
                                ? Text(
                                    company.name.substring(0, 1).toUpperCase(),
                                    style: GoogleFonts.outfit(fontSize: 32, fontWeight: FontWeight.bold, color: AppColors.accent),
                                  )
                                : null,
                          ),
                          const SizedBox(height: 14),

                          // Agency Name & Verified Badge
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  company.name,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.outfit(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.verified_rounded, color: Color(0xFF0284C7), size: 22),
                            ],
                          ),
                          const SizedBox(height: 6),

                          // Official License Tag
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF047857).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'VERIFIED REAL ESTATE AGENCY • DIRECT MANDATES',
                              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF047857), letterSpacing: 0.5),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Bio / Description
                          Text(
                            company.bio ?? 'Verified real estate agency showcasing exclusive properties, verified land plots, and luxury housing developments.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 13.5, color: Color(0xFF475569)),
                          ),
                          const SizedBox(height: 16),

                          // Contact Info Row
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 16,
                            runSpacing: 8,
                            children: [
                              if (company.address != null && company.address!.isNotEmpty)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.location_on_outlined, size: 14, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Text(company.address!, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                  ],
                                ),
                              if (company.phone != null && company.phone!.isNotEmpty)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.phone_outlined, size: 14, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Text(company.phone!, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                  ],
                                ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Actions: Chat on WhatsApp & Share Showroom
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF25D366),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  elevation: 0,
                                ),
                                icon: const Icon(Icons.chat_bubble_rounded, size: 16),
                                label: const Text('Chat with Agency', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                onPressed: () => _openAgencyWhatsApp(company),
                              ),
                              const SizedBox(width: 12),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF0F172A),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  side: BorderSide(color: Colors.grey.shade300),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                icon: const Icon(Icons.share_outlined, size: 16),
                                label: const Text('Share Showroom', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                onPressed: () => _shareShowroom(context, company),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const Divider(height: 1),

                // ── Exclusive Property Inventory Header ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Exclusive Agency Portfolio',
                        style: GoogleFonts.outfit(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('Zero Competitors', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black54)),
                      ),
                    ],
                  ),
                ),

                // ── Exclusive Inventory Grid ──
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  child: propertiesAsync.when(
                    loading: () => const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator())),
                    error: (err, stack) => Center(child: Text('Error loading properties: $err')),
                    data: (properties) {
                      if (properties.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(40),
                          alignment: Alignment.center,
                          child: Column(
                            children: [
                              Icon(Icons.inventory_2_outlined, size: 48, color: Colors.grey.shade400),
                              const SizedBox(height: 12),
                              const Text('No properties currently published by this agency.', style: TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 6),
                              const Text('Check back soon or chat directly with the agency desk.', style: TextStyle(color: Colors.grey, fontSize: 12)),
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
                            itemCount: properties.length,
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: isWide ? 3 : 1,
                              crossAxisSpacing: 18,
                              mainAxisSpacing: 18,
                              childAspectRatio: isWide ? 0.8 : 0.88,
                            ),
                            itemBuilder: (context, index) {
                              final p = properties[index];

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
                                    // Property Image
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

                                    // Content
                                    Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            currencyFormat.format(p.price),
                                            style: GoogleFonts.outfit(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                              color: const Color(0xFF0F172A),
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            p.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                          ),
                                          const SizedBox(height: 4),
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
                                          Row(
                                            children: [
                                              Expanded(
                                                child: OutlinedButton(
                                                  style: OutlinedButton.styleFrom(
                                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                  ),
                                                  onPressed: () => context.go('/properties/${p.id}'),
                                                  child: const Text('View Details', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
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
                                                label: const Text('Inquire', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                                onPressed: () {
                                                  final phone = company.phone?.replaceAll(RegExp(r'[^0-9]'), '') ?? '2348000000000';
                                                  final text = 'Hello ${company.name}, I am inquiring about "${p.title}" (${currencyFormat.format(p.price)}) on your showroom.';
                                                  launchUrl(Uri.parse('https://api.whatsapp.com/send?phone=$phone&text=${Uri.encodeComponent(text)}'), mode: LaunchMode.externalApplication);
                                                },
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
                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }
}
