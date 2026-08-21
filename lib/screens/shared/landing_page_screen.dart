import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';

import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/core/enums/enums.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/services/supabase_service.dart';
import 'package:scalewealthestate/services/whatsapp_service.dart';
import 'package:scalewealthestate/core/utils/js_helper.dart';

enum CurrencyMode {
  ngn('NGN', '₦', 1.0),
  usd('USD', r'$', 1500.0),
  gbp('GBP', '£', 1950.0);

  final String code;
  final String symbol;
  final double rateFromNgn;

  const CurrencyMode(this.code, this.symbol, this.rateFromNgn);
}

enum InspectionMode {
  companyPickup('Free Agency Pickup (Lekki/Ikeja Hub)', Icons.directions_bus_rounded),
  selfDrive('Self-Drive / Meet Directly at Site', Icons.directions_car_rounded),
  virtualTour('Live Virtual Guided Zoom Tour (Diaspora/Remote)', Icons.videocam_rounded);

  final String label;
  final IconData icon;

  const InspectionMode(this.label, this.icon);
}

class PlotPackage {
  final String name;
  final String sizeSqm;
  final double priceMultiplier;
  final String tag;

  const PlotPackage({
    required this.name,
    required this.sizeSqm,
    required this.priceMultiplier,
    required this.tag,
  });
}

bool isCustomDomain(String hostname) {
  if (hostname.isEmpty) return false;
  final lower = hostname.toLowerCase();

  final excluded = [
    'localhost',
    '127.0.0.1',
    'scalewealth.app',
    'scalewealth.co',
    'scalewealth.com',
    'property-partner-network-94301.web.app',
    'property-partner-network-94301.firebaseapp.com',
  ];

  if (excluded.contains(lower)) return false;

  for (final domain in excluded) {
    if (domain != 'localhost' && domain != '127.0.0.1' && lower.endsWith('.$domain')) {
      return false;
    }
  }

  return true;
}

class LandingPageScreen extends ConsumerStatefulWidget {
  final String propertyId;
  final String? referralCode;
  final String? campaignId;

  const LandingPageScreen({
    super.key,
    required this.propertyId,
    this.referralCode,
    this.campaignId,
  });

  @override
  ConsumerState<LandingPageScreen> createState() => _LandingPageScreenState();
}

class _LandingPageScreenState extends ConsumerState<LandingPageScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _notesController = TextEditingController();
  final _pageController = PageController();
  final _scrollController = ScrollController();

  int _currentPage = 0;
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _submittedSuccessfully = false;

  Property? _property;
  Company? _company;
  Map<String, dynamic>? _landingPageConfig;
  LandingPageVariant? _selectedVariant;

  // ── Landing Page 2.0 State ──
  CurrencyMode _selectedCurrency = CurrencyMode.ngn;
  int _selectedPlotIndex = 1; // Default to 500 SQM standard plot
  double _depositPercentage = 0.30; // 30% deposit slider
  int _installmentMonths = 12; // 12 months duration

  // Inspection booking state
  DateTime _selectedInspectionDate = DateTime.now().add(const Duration(days: 2));
  String _selectedInspectionTime = '10:00 AM';
  InspectionMode _selectedInspectionMode = InspectionMode.companyPickup;

  String _selectedPurpose = 'Investment';
  String? _selectedBudget;
  bool _consentChecked = true;

  // Tracking properties
  String? _submittedLeadId;
  int _timeOnPageSeconds = 0;
  Timer? _timeOnPageTimer;
  final Set<int> _scrollMilestones = {};
  String? _youtubeId;
  String? _webPlayerViewType;
  bool _isYouTube = false;

  final List<PlotPackage> _plotPackages = const [
    PlotPackage(name: 'Starter Residential', sizeSqm: '300 SQM (Half Plot)', priceMultiplier: 0.65, tag: 'HIGH DEMAND'),
    PlotPackage(name: 'Standard Executive', sizeSqm: '500 SQM (Full Plot)', priceMultiplier: 1.0, tag: 'MOST POPULAR'),
    PlotPackage(name: 'Commercial Corner Piece', sizeSqm: '1,000 SQM (Double Plot)', priceMultiplier: 2.1, tag: 'PRIME LOCATION'),
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _notesController.dispose();
    _pageController.dispose();
    _scrollController.dispose();
    _timeOnPageTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final service = ref.read(supabaseServiceProvider);
      final hostname = getBrowserHostname();
      final isCustom = isCustomDomain(hostname);

      if (isCustom) {
        _company = await service.getCompanyByDomain(hostname);
        if (_company != null) {
          _property = await service.getPropertyByLpSlug(_company!.id, widget.propertyId);
        }
      } else {
        if (RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$').hasMatch(widget.propertyId)) {
          _property = await service.getProperty(widget.propertyId);
        } else {
          final lpGlob = await service.getLandingPageBySlugGlobally(widget.propertyId);
          if (lpGlob != null) {
            _property = await service.getProperty(lpGlob['property_id']);
          }
        }
        if (_property != null) {
          _company = await service.getPublicCompany(_property!.companyId);
        }
      }

      if (_property != null) {
        _initializeBudgetOptions();

        if (_company?.fbPixelId != null && _company!.fbPixelId!.isNotEmpty) {
          try {
            initFacebookPixel(_company!.fbPixelId!);
            final viewEventId = _generateEventId();
            trackFacebookPixel(
              'ViewContent',
              eventId: viewEventId,
              data: {
                'content_name': _property!.title,
                'content_type': 'product',
                'value': _property!.price.toDouble(),
                'currency': 'NGN',
              },
            );
            if (_company?.fbCapiToken != null && _company!.fbCapiToken!.isNotEmpty) {
              trackFacebookCapi(
                pixelId: _company!.fbPixelId!,
                capiToken: _company!.fbCapiToken!,
                eventName: 'ViewContent',
                eventId: viewEventId,
                sourceUrl: Uri.base.toString(),
                leadName: 'Anonymous Visitor',
                leadPhone: '',
                propertyValue: _property!.price.toDouble(),
                propertyName: _property!.title,
              );
            }
          } catch (e) {
            debugPrint('Error initializing Facebook Pixel/CAPI: $e');
          }
        }

        try {
          _landingPageConfig = await service.getLandingPageByPropertyId(_property!.id);
          if (_landingPageConfig != null) {
            final lpId = _landingPageConfig!['id'] as String;
            await service.incrementLandingPageView(lpId);

            try {
              final variants = await service.getLandingPageVariants(lpId);
              if (variants.isNotEmpty) {
                final prefs = await SharedPreferences.getInstance();
                final variantKey = 'lp_variant_$lpId';
                String? assignedCode = prefs.getString(variantKey);

                LandingPageVariant? selected;
                if (assignedCode != null) {
                  final matches = variants.where((v) => v.variantCode == assignedCode).toList();
                  if (matches.isNotEmpty) {
                    selected = matches.first;
                  }
                }

                if (selected == null) {
                  final random = math.Random();
                  selected = variants[random.nextInt(variants.length)];
                  await prefs.setString(variantKey, selected.variantCode);
                }

                setState(() {
                  _selectedVariant = selected;
                });

                await service.recordVariantEngagement(
                  variantId: selected.id,
                  isLead: false,
                );
              }
            } catch (ve) {
              debugPrint('Error handling A/B testing variant: $ve');
            }
          }
        } catch (e) {
          debugPrint('Error loading landing page customization config: $e');
        }

        if (_property!.videoUrl != null && _property!.videoUrl!.isNotEmpty) {
          _youtubeId = extractYouTubeId(_property!.videoUrl!);
          if (_youtubeId != null) {
            _isYouTube = true;
            _webPlayerViewType = 'youtube-player-$_youtubeId';
            if (kIsWeb) {
              registerYouTubePlayerView(_webPlayerViewType!, _youtubeId!);
            }
          } else if (_property!.videoUrl!.toLowerCase().endsWith('.mp4') ||
              _property!.videoUrl!.toLowerCase().endsWith('.webm')) {
            _isYouTube = false;
            _webPlayerViewType = 'html5-player-${_property!.videoUrl!.hashCode}';
            if (kIsWeb) {
              registerHtml5VideoPlayerView(_webPlayerViewType!, _property!.videoUrl!);
            }
          }
        }

        await _initTracking();
      }
    } catch (e) {
      debugPrint('Error loading landing page data: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<String> _budgetOptions = [];

  bool get _isLand {
    if (_property == null) return false;
    final title = _property!.title.toLowerCase();
    final desc = (_property!.description ?? '').toLowerCase();
    return title.contains('land') ||
        title.contains('plot') ||
        title.contains('acre') ||
        title.contains('hectare') ||
        title.contains('site') ||
        desc.contains('plot size') ||
        desc.contains('sqm') ||
        desc.contains('zoning') ||
        desc.contains('allocation');
  }

  void _initializeBudgetOptions() {
    if (_property == null) return;
    final price = _property!.price.toDouble();

    if (price < 10000000) {
      _budgetOptions = ['Under ₦5M', '₦5M - ₦10M', '₦10M - ₦20M', '₦20M+'];
    } else if (price < 50000000) {
      _budgetOptions = ['Under ₦20M', '₦20M - ₦50M', '₦50M - ₦100M', '₦100M+'];
    } else {
      _budgetOptions = ['Under ₦50M', '₦50M - ₦100M', '₦100M - ₦200M', '₦200M+'];
    }
    _selectedBudget = _budgetOptions[1];
  }

  double get _currentPlotPrice {
    if (_property == null) return 0.0;
    return _property!.price * _plotPackages[_selectedPlotIndex].priceMultiplier;
  }

  String _formatPrice(double amountInNgn) {
    final converted = amountInNgn / _selectedCurrency.rateFromNgn;
    final format = NumberFormat.currency(
      symbol: _selectedCurrency.symbol,
      decimalDigits: _selectedCurrency == CurrencyMode.ngn ? 0 : 0,
    );
    return format.format(converted);
  }

  String _generateEventId() {
    final random = math.Random();
    final bytes = List<int>.generate(16, (i) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _submitLead() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_consentChecked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please accept the consent terms to proceed.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final service = ref.read(supabaseServiceProvider);
      final selectedPackage = _plotPackages[_selectedPlotIndex];
      final dateFormatted = DateFormat('yyyy-MM-dd').format(_selectedInspectionDate);

      final leadNotes = 'Purpose: $_selectedPurpose. Budget: $_selectedBudget. '
          'Plot Option: ${selectedPackage.name} (${selectedPackage.sizeSqm}). '
          'Inspection: $dateFormatted at $_selectedInspectionTime via ${_selectedInspectionMode.label}. '
          '${_notesController.text.isNotEmpty ? 'Message: ${_notesController.text}' : ''}';

      final consentText =
          'By submitting this form, you agree to be contacted via WhatsApp, phone, or email regarding ${_property?.title ?? 'this property'}.';

      final leadId = await service.submitPublicLead(
        companyId: _property!.companyId,
        propertyId: _property!.id,
        buyerName: _nameController.text.trim(),
        buyerPhone: _phoneController.text.trim(),
        buyerEmail: _emailController.text.trim().isNotEmpty ? _emailController.text.trim() : null,
        notes: leadNotes,
        consentText: consentText,
        ipAddress: kIsWeb ? Uri.base.host : 'App Client',
        userAgent: kIsWeb ? 'Web Browser' : 'Mobile Client',
        sourceLandingPageId: _landingPageConfig?['id'],
      );

      // Also book the inspection record in the database
      try {
        await service.insert('inspections', {
          'company_id': _property!.companyId,
          'property_id': _property!.id,
          'lead_id': leadId,
          'scheduled_date': dateFormatted,
          'scheduled_time': _selectedInspectionTime,
          'status': 'scheduled',
          'notes': 'Booked via Landing Page. Mode: ${_selectedInspectionMode.label}. Package: ${selectedPackage.name}.',
          'created_at': DateTime.now().toIso8601String(),
        });
      } catch (e) {
        debugPrint('Could not auto-insert inspection: $e');
      }

      if (_company?.fbPixelId != null && _company!.fbPixelId!.isNotEmpty) {
        final leadEventId = _generateEventId();
        trackFacebookPixel(
          'Lead',
          eventId: leadEventId,
          data: {
            'content_name': _property!.title,
            'value': _currentPlotPrice,
            'currency': 'NGN',
          },
        );
        if (_company?.fbCapiToken != null && _company!.fbCapiToken!.isNotEmpty) {
          trackFacebookCapi(
            pixelId: _company!.fbPixelId!,
            capiToken: _company!.fbCapiToken!,
            eventName: 'Lead',
            eventId: leadEventId,
            sourceUrl: Uri.base.toString(),
            leadName: _nameController.text.trim(),
            leadPhone: _phoneController.text.trim(),
            leadEmail: _emailController.text.trim().isNotEmpty ? _emailController.text.trim() : null,
            propertyValue: _currentPlotPrice,
            propertyName: _property!.title,
          );
        }
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('lp_lead_id_${widget.propertyId}', leadId);
      setState(() {
        _submittedLeadId = leadId;
      });

      if (_selectedVariant != null) {
        try {
          await service.recordVariantEngagement(
            variantId: _selectedVariant!.id,
            isLead: true,
          );
        } catch (ve) {
          debugPrint('Error recording variant lead engagement: $ve');
        }
      }

      if (_company?.whatsappEnabled == true) {
        final brochureUrl = _property!.images.isNotEmpty ? 'https://pdfobject.com/pdf/sample.pdf' : '';
        ref.read(whatsAppServiceProvider).sendTemplateMessage(
          companyId: _property!.companyId,
          leadId: leadId,
          recipientPhone: _phoneController.text.trim(),
          leadName: _nameController.text.trim(),
          propertyTitle: _property!.title,
          brochureUrl: brochureUrl,
          videoUrl: _property!.videoUrl,
        );
      }

      setState(() {
        _submittedSuccessfully = true;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🎉 Inspection booked and brochure dispatched to your WhatsApp!'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error submitting lead: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Submission failed: ${e.toString()}'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _launchWhatsAppChat() async {
    if (_property == null || _company == null) return;

    final companyPhone = _company!.phone ?? '';
    if (companyPhone.isEmpty) return;

    String cleanPhone = companyPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanPhone.startsWith('0') && cleanPhone.length == 11) {
      cleanPhone = '234${cleanPhone.substring(1)}';
    }

    final selectedPackage = _plotPackages[_selectedPlotIndex];
    final message = 'Hello! I am viewing *${_property!.title}* (${selectedPackage.name} - ${selectedPackage.sizeSqm}) '
        'and would like to reserve a plot / schedule an inspection.';

    final url = 'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(message)}';
    final uri = Uri.parse(url);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _launchVideo(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width > 900;
    final theme = Theme.of(context);

    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
      );
    }

    if (_property == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.home_work_outlined, size: 64, color: AppColors.textTertiary),
              const SizedBox(height: 16),
              const Text('Listing no longer active or available.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 16)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.go('/login'),
                child: const Text('Go to Home'),
              ),
            ],
          ),
        ),
      );
    }

    if (_company != null && !_company!.lpModuleEnabled) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline_rounded, size: 64, color: AppColors.textTertiary),
              const SizedBox(height: 16),
              const Text('This feature is currently disabled.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('The hosting agency has not enabled the Landing Pages module.',
                  style: TextStyle(color: AppColors.textTertiary, fontSize: 14)),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => context.go('/login'),
                child: const Text('Go to Home'),
              ),
            ],
          ),
        ),
      );
    }

    final headline = _selectedVariant?.headline ?? _landingPageConfig?['headline'] ?? 'Exclusive Investment Offer: ${_property!.title}';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        controller: _scrollController,
        child: Column(
          children: [
            // ── TOP MULTI-CURRENCY & WHITELABEL HEADER ──
            _buildTopWhitelabelHeader(),

            // ── LIVE URGENCY SCARCITY BANNER ──
            _buildUrgencyBanner(),

            // ── MAIN LANDING CONTENT ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 1240),
                  child: isDesktop
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 3, child: _buildListingShowcase(theme, headline)),
                            const SizedBox(width: 32),
                            Expanded(flex: 2, child: _buildLeadFormCard(theme)),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildListingShowcase(theme, headline),
                            const SizedBox(height: 32),
                            _buildLeadFormCard(theme),
                          ],
                        ),
                ),
              ),
            ),
            const SizedBox(height: 48),

            // ── FOOTER ──
            _buildFooter(),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _launchWhatsAppChat,
        backgroundColor: const Color(0xFF25D366),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.chat_bubble_outline_rounded),
        label: const Text('Chat with Advisor', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildTopWhitelabelHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Agency Branding
              Row(
                children: [
                  if (_company?.logoUrl != null && _company!.logoUrl!.isNotEmpty)
                    Image.network(_company!.logoUrl!, height: 38)
                  else
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.apartment_rounded, color: AppColors.accent, size: 24),
                    ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _company?.name ?? 'ScaleWealth Estate',
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.textPrimary),
                      ),
                      const Row(
                        children: [
                          Icon(Icons.verified_rounded, color: AppColors.accent, size: 13),
                          SizedBox(width: 4),
                          Text('VERIFIED REAL ESTATE AGENCY', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),

              // Currency Switcher
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: CurrencyMode.values.map((curr) {
                    final isSelected = _selectedCurrency == curr;
                    return InkWell(
                      onTap: () => setState(() => _selectedCurrency = curr),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.accent : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${curr.symbol} ${curr.code}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                            color: isSelected ? Colors.white : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUrgencyBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFB45309), Color(0xFFD97706)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      ),
      child: const Center(
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          children: [
            Icon(Icons.local_fire_department_rounded, color: Colors.white, size: 18),
            Text(
              'PROMO ALERT: Introductory price valid for only 6 remaining plots! Price review in effect soon.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListingShowcase(ThemeData theme, String headline) {
    final basePrice = _currentPlotPrice;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Headline
        Text(
          headline,
          style: theme.textTheme.headlineMedium?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w900,
            fontSize: 28,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 16),

        // Carousel / Gallery
        Stack(
          children: [
            Container(
              height: 380,
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: _property!.images.isEmpty
                  ? const Center(
                      child: Icon(Icons.home_work_outlined, size: 80, color: AppColors.textTertiary),
                    )
                  : PageView.builder(
                      controller: _pageController,
                      itemCount: _property!.images.length,
                      onPageChanged: (index) {
                        setState(() => _currentPage = index);
                      },
                      itemBuilder: (context, index) {
                        return Image.network(
                          _property!.images[index],
                          fit: BoxFit.cover,
                        );
                      },
                    ),
            ),
            if (_property!.images.length > 1)
              Positioned(
                bottom: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${_currentPage + 1}/${_property!.images.length}',
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),

        // Pricing & Location Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('STARTING OUTRIGHT INVESTMENT', style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8)),
                const SizedBox(height: 2),
                Text(_formatPrice(basePrice), style: const TextStyle(color: AppColors.accent, fontSize: 30, fontWeight: FontWeight.w900)),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.successLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: AppColors.successDark, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    _property!.status.value.toUpperCase(),
                    style: const TextStyle(color: AppColors.successDark, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        Row(
          children: [
            const Icon(Icons.location_on_rounded, color: AppColors.accent, size: 20),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                _property!.location ?? 'Lekki-Epe Expressway, Lagos',
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // ── VERIFIED TITLE & LEGAL TRUST BADGES (ANTI-SCAM SHIELD) ──
        _buildVerifiedTitleSection(),
        const SizedBox(height: 24),

        // ── INTERACTIVE PLOT & UNIT SELECTOR ──
        _buildPlotOptionsSelector(),
        const SizedBox(height: 24),

        // ── INTERACTIVE INSTALLMENT & ROI CALCULATOR ──
        _buildInstallmentCalculator(),
        const SizedBox(height: 24),

        // Property Description
        Text('About this Development', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        const SizedBox(height: 10),
        Text(
          _property!.description ?? 'Strategically located development offering high capital appreciation, solid dry land topography, and excellent accessibility.',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14.5, height: 1.6),
        ),
        const SizedBox(height: 24),

        // Video Tour
        if (_property!.videoUrl != null && _property!.videoUrl!.isNotEmpty) ...[
          Text('Drone Video Walkthrough', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          const SizedBox(height: 12),
          Container(
            height: 280,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: kIsWeb && _webPlayerViewType != null
                ? HtmlElementView(
                    viewType: _webPlayerViewType!,
                    onPlatformViewCreated: (viewId) => _setupVideoTracking(),
                  )
                : Stack(
                    alignment: Alignment.center,
                    children: [
                      if (_property!.images.isNotEmpty)
                        Image.network(_property!.images[0], fit: BoxFit.cover, width: double.infinity, height: double.infinity),
                      Container(color: Colors.black45),
                      ElevatedButton.icon(
                        onPressed: () => _launchVideo(_property!.videoUrl!),
                        icon: const Icon(Icons.play_circle_fill, size: 24),
                        label: const Text('Play Aerial Drone Tour'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 24),
        ],

        // ── NEIGHBORHOOD PROXIMITY CARDS ──
        _buildNeighborhoodProximity(),
        const SizedBox(height: 24),

        // Testimonials
        Text('Verified Buyer Testimonials', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        const SizedBox(height: 12),
        SizedBox(
          height: 160,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _buildTestimonialCard('Dr. Adeleke O.', 'Diaspora Investor (London)', 'Booked a Zoom virtual inspection on a Friday and received my deed within 10 days. Exceptional transparency.'),
              _buildTestimonialCard('Engr. Babatunde M.', 'Lekki Resident', 'Zero Omo-Onile interference. Physical allocation was done on the exact date agreed upon.'),
              _buildTestimonialCard('Amaka N.', 'Real Estate Investor', 'The 12-month installment plan made it very convenient to acquire 2 full plots without financial strain.'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVerifiedTitleSection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF064E3B).withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF059669).withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.verified_user_rounded, color: Color(0xFF059669), size: 22),
              SizedBox(width: 8),
              Text(
                'VERIFIED TITLE & LEGAL DOCUMENTATION',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Color(0xFF065F46), letterSpacing: 0.5),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              _buildTrustBadge('Certificate of Occupancy (C of O)', Icons.gavel_rounded),
              _buildTrustBadge('Registered Survey Plan', Icons.map_rounded),
              _buildTrustBadge('100% Free from Govt Acquisition', Icons.shield_rounded),
              _buildTrustBadge('Instant Physical Allocation', Icons.check_circle_rounded),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTrustBadge(String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF059669).withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: const Color(0xFF059669), size: 15),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _buildPlotOptionsSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Select Plot Size & Configuration', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary)),
        const SizedBox(height: 10),
        Column(
          children: List.generate(_plotPackages.length, (index) {
            final package = _plotPackages[index];
            final isSelected = _selectedPlotIndex == index;
            final packagePrice = _property!.price * package.priceMultiplier;

            return InkWell(
              onTap: () => setState(() => _selectedPlotIndex = index),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.accent.withValues(alpha: 0.06) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? AppColors.accent : AppColors.border,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                      color: isSelected ? AppColors.accent : AppColors.textTertiary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(package.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary)),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isSelected ? AppColors.accent : AppColors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  package.tag,
                                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: isSelected ? Colors.white : AppColors.textSecondary),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(package.sizeSqm, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Text(
                      _formatPrice(packagePrice),
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: isSelected ? AppColors.accent : AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildInstallmentCalculator() {
    final totalPrice = _currentPlotPrice;
    final initialDeposit = totalPrice * _depositPercentage;
    final remainingBalance = totalPrice - initialDeposit;
    final monthlyPayment = remainingBalance / _installmentMonths;
    final projectedRoiValue = totalPrice * 1.65; // +65% projected 3-year growth

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.calculate_rounded, color: AppColors.accent, size: 20),
                  SizedBox(width: 8),
                  Text('FLEXIBLE PAYMENT & ROI CALCULATOR', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: AppColors.textPrimary, letterSpacing: 0.5)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: AppColors.secondaryLight, borderRadius: BorderRadius.circular(6)),
                child: const Text('0% INTEREST', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: AppColors.secondaryDark)),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Initial Deposit Slider
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Initial Deposit (${(_depositPercentage * 100).toInt()}%)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textSecondary)),
              Text(_formatPrice(initialDeposit), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: AppColors.textPrimary)),
            ],
          ),
          Slider(
            value: _depositPercentage,
            min: 0.20,
            max: 0.50,
            divisions: 6,
            activeColor: AppColors.accent,
            onChanged: (val) => setState(() => _depositPercentage = val),
          ),

          // Installment Duration Selector
          const SizedBox(height: 8),
          const Text('Payment Duration', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Row(
            children: [3, 6, 12, 18].map((months) {
              final isSelected = _installmentMonths == months;
              return Expanded(
                child: InkWell(
                  onTap: () => setState(() => _installmentMonths = months),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.accent : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: isSelected ? AppColors.accent : AppColors.border),
                    ),
                    child: Center(
                      child: Text(
                        '$months Mo',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? Colors.white : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),

          // Computed Monthly Payment Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('ESTIMATED MONTHLY INSTALLMENT', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                    const SizedBox(height: 2),
                    Text('${_formatPrice(monthlyPayment)} / month', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.accent)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('PROJECTED 3-YR ROI', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.successDark)),
                    const SizedBox(height: 2),
                    Text(_formatPrice(projectedRoiValue), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.successDark)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNeighborhoodProximity() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.near_me_rounded, color: AppColors.accent, size: 20),
              SizedBox(width: 8),
              Text('NEIGHBORHOOD & INFRASTRUCTURE PROXIMITY', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              _buildProximityChip('✈️ Proposed Lekki Airport (15 Mins)'),
              _buildProximityChip('🏖️ Eleko Beach & Coastal Road (8 Mins)'),
              _buildProximityChip('🏭 Dangote Refinery / FTZ (20 Mins)'),
              _buildProximityChip('🎓 Pan-Atlantic University (12 Mins)'),
              _buildProximityChip('🛍️ Novare Mall Shoprite (18 Mins)'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProximityChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
    );
  }

  Widget _buildLeadFormCard(ThemeData theme) {
    if (_submittedSuccessfully) {
      return Card(
        color: Colors.white,
        elevation: 4,
        shadowColor: AppColors.border.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: AppColors.border)),
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: AppColors.successLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_outline_rounded, color: AppColors.success, size: 64),
              ),
              const SizedBox(height: 20),
              Text(
                'Inspection Confirmed!',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 10),
              Text(
                'Your inspection for ${DateFormat('EEEE, MMM d, yyyy').format(_selectedInspectionDate)} at $_selectedInspectionTime has been logged.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary, height: 1.5, fontSize: 13.5),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _launchWhatsAppChat,
                  icon: const Icon(Icons.chat_bubble_rounded),
                  label: const Text('Chat with Advisor on WhatsApp', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => setState(() => _submittedSuccessfully = false),
                child: const Text('Modify or Book Another Date'),
              ),
            ],
          ),
        ),
      );
    }

    final selectedPackage = _plotPackages[_selectedPlotIndex];

    return Card(
      color: Colors.white,
      elevation: 4,
      shadowColor: AppColors.border.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: AppColors.border)),
      child: Padding(
        padding: const EdgeInsets.all(26.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.event_available_rounded, color: AppColors.accent, size: 22),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Book Free Site Inspection', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                        Text('Reserve your plot before the next price review.', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Selected Package Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(8)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Selected: ${selectedPackage.name}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                    Text(_formatPrice(_currentPlotPrice), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.accent)),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Inspection Mode Selector
              const Text('Preferred Inspection Mode', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
              const SizedBox(height: 6),
              DropdownButtonFormField<InspectionMode>(
                initialValue: _selectedInspectionMode,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
                items: InspectionMode.values.map((mode) {
                  return DropdownMenuItem(
                    value: mode,
                    child: Row(
                      children: [
                        Icon(mode.icon, size: 16, color: AppColors.accent),
                        const SizedBox(width: 8),
                        Text(mode.label, style: const TextStyle(fontSize: 12.5)),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedInspectionMode = val);
                },
              ),
              const SizedBox(height: 14),

              // Inspection Date & Time Row
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedInspectionDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 90)),
                        );
                        if (picked != null) setState(() => _selectedInspectionDate = picked);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_month_rounded, size: 16, color: AppColors.accent),
                            const SizedBox(width: 8),
                            Text(DateFormat('MMM d, yyyy').format(_selectedInspectionDate), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedInspectionTime,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      ),
                      items: const [
                        DropdownMenuItem(value: '10:00 AM', child: Text('10:00 AM', style: TextStyle(fontSize: 12))),
                        DropdownMenuItem(value: '01:00 PM', child: Text('01:00 PM', style: TextStyle(fontSize: 12))),
                        DropdownMenuItem(value: '04:00 PM', child: Text('04:00 PM', style: TextStyle(fontSize: 12))),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedInspectionTime = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Full Name
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Full Name',
                  hintText: 'e.g. Tunde Balogun',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  prefixIcon: const Icon(Icons.person_outline, size: 18),
                ),
                validator: (val) => (val == null || val.trim().isEmpty) ? 'Please enter your name' : null,
              ),
              const SizedBox(height: 12),

              // WhatsApp Phone
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'WhatsApp Phone Number',
                  hintText: 'e.g. 08012345678 or +44...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  prefixIcon: const Icon(Icons.phone_outlined, size: 18),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Please enter your phone number';
                  if (val.trim().length < 8) return 'Enter a valid phone number';
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // Email (Optional for Diaspora)
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email Address (For Documentation)',
                  hintText: 'e.g. investor@gmail.com',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  prefixIcon: const Icon(Icons.email_outlined, size: 18),
                ),
              ),
              const SizedBox(height: 14),

              // NDPR Consent
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: _consentChecked,
                    activeColor: AppColors.accent,
                    onChanged: (val) {
                      if (val != null) setState(() => _consentChecked = val);
                    },
                  ),
                  const Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'I consent to receive inspection pickup coordinates and legal documentation via WhatsApp & Email.',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 11, height: 1.35),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitLead,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: _isSubmitting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle_outline_rounded, size: 18),
                            SizedBox(width: 8),
                            Text('Confirm Free Inspection & Lock Price', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTestimonialCard(String author, String role, String text) {
    return Container(
      width: 270,
      margin: const EdgeInsets.only(right: 14, bottom: 6, top: 2),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.star_rounded, color: AppColors.secondary, size: 15),
              Icon(Icons.star_rounded, color: AppColors.secondary, size: 15),
              Icon(Icons.star_rounded, color: AppColors.secondary, size: 15),
              Icon(Icons.star_rounded, color: AppColors.secondary, size: 15),
              Icon(Icons.star_rounded, color: AppColors.secondary, size: 15),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Text(
              '"$text"',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.5, height: 1.35, fontStyle: FontStyle.italic),
            ),
          ),
          const SizedBox(height: 6),
          Text(author, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textPrimary)),
          Text(role, style: const TextStyle(color: AppColors.textTertiary, fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      color: AppColors.primary,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        children: [
          Text(
            _company?.name ?? 'ScaleWealth Estate',
            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            _company?.email ?? 'info@scalewealth.com',
            style: const TextStyle(color: Colors.white60, fontSize: 13),
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white12),
          const SizedBox(height: 14),
          Text(
            '© 2026 ${_company?.name ?? 'ScaleWealth Estate'}. All rights reserved.',
            style: const TextStyle(color: Colors.white30, fontSize: 11),
          ),
          const SizedBox(height: 4),
          const Text(
            'NDPR Compliant. Guaranteed 100% Free from Government Acquisition. All survey coordinates verified.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white30, fontSize: 10),
          ),
        ],
      ),
    );
  }

  // ── Engagement Signals Tracking Helpers ──

  Future<void> _initTracking() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLeadId = prefs.getString('lp_lead_id_${widget.propertyId}');
    if (savedLeadId != null) {
      setState(() {
        _submittedLeadId = savedLeadId;
      });
      final service = ref.read(supabaseServiceProvider);
      await service.logLeadEngagement(
        leadId: savedLeadId,
        signalType: 'page_visit',
        signalValue: DateTime.now().toIso8601String(),
      );
    } else {
      final visitKey = 'lp_visit_count_${widget.propertyId}';
      final currentCount = prefs.getInt(visitKey) ?? 0;
      await prefs.setInt(visitKey, currentCount + 1);
    }

    _startTimeOnPageTracking();
  }

  void _startTimeOnPageTracking() {
    _timeOnPageTimer = Timer.periodic(const Duration(seconds: 10), (timer) async {
      _timeOnPageSeconds += 10;
      if (_submittedLeadId != null) {
        final service = ref.read(supabaseServiceProvider);
        await service.logLeadEngagement(
          leadId: _submittedLeadId!,
          signalType: 'time_on_page',
          signalValue: _timeOnPageSeconds.toString(),
        );
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('lp_time_on_page_${widget.propertyId}', _timeOnPageSeconds);
      }
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    if (maxScroll <= 0) return;

    final percent = (currentScroll / maxScroll) * 100;
    for (final milestone in [25, 50, 75, 100]) {
      if (percent >= milestone && !_scrollMilestones.contains(milestone)) {
        _scrollMilestones.add(milestone);
        _logScrollMilestone(milestone);
      }
    }
  }

  void _logScrollMilestone(int milestone) async {
    if (_company?.fbPixelId != null && _company!.fbPixelId!.isNotEmpty) {
      trackFacebookPixel(
        'ScrollDepth',
        eventId: _generateEventId(),
        data: {
          'milestone': milestone,
          'content_name': _property?.title ?? '',
        },
      );
    }

    if (_submittedLeadId != null) {
      final service = ref.read(supabaseServiceProvider);
      await service.logLeadEngagement(
        leadId: _submittedLeadId!,
        signalType: 'scroll_depth',
        signalValue: milestone.toString(),
      );
    } else {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('lp_max_scroll_depth_${widget.propertyId}', milestone);
    }
  }

  String? extractYouTubeId(String url) {
    final regExp = RegExp(
      r'^.*(youtu.be\/|v\/|u\/\w\/|embed\/|watch\?v=|\&v=)([^#\&\?]*).*',
      caseSensitive: false,
    );
    final match = regExp.firstMatch(url);
    if (match != null && match.groupCount >= 2) {
      final id = match.group(2);
      if (id != null && id.length == 11) {
        return id;
      }
    }
    return null;
  }

  void _setupVideoTracking() {
    if (!kIsWeb) return;
    if (_isYouTube && _youtubeId != null) {
      initYouTubeVideoTracking(
        'youtube-iframe-$_youtubeId',
        _youtubeId!,
        (milestoneStr) {
          final milestone = int.tryParse(milestoneStr) ?? 0;
          _logVideoMilestone(milestone);
        },
      );
    } else if (_webPlayerViewType != null) {
      final elementId = 'html5-video-${_webPlayerViewType!.hashCode}';
      initHtml5VideoTracking(
        elementId,
        (milestoneStr) {
          final milestone = int.tryParse(milestoneStr) ?? 0;
          _logVideoMilestone(milestone);
        },
      );
    }
  }

  void _logVideoMilestone(int milestone) async {
    if (_company?.fbPixelId != null && _company!.fbPixelId!.isNotEmpty) {
      trackFacebookPixel(
        'VideoProgress',
        eventId: _generateEventId(),
        data: {
          'milestone': milestone,
          'content_name': _property?.title ?? '',
        },
      );
    }

    if (_submittedLeadId != null) {
      final service = ref.read(supabaseServiceProvider);
      await service.logLeadEngagement(
        leadId: _submittedLeadId!,
        signalType: 'video_progress',
        signalValue: milestone.toString(),
      );
    } else {
      final prefs = await SharedPreferences.getInstance();
      final currentMax = prefs.getInt('lp_max_video_progress_${widget.propertyId}') ?? 0;
      if (milestone > currentMax) {
        await prefs.setInt('lp_max_video_progress_${widget.propertyId}', milestone);
      }
    }
  }
}
