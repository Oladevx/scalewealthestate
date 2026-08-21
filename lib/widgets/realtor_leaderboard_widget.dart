import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/models/realtor_rank.dart';

class RealtorLeaderboardWidget extends StatelessWidget {
  final double personalSales;
  final String referralCode;

  const RealtorLeaderboardWidget({
    super.key,
    required this.personalSales,
    required this.referralCode,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0);
    final currentRank = RealtorRank.fromSales(personalSales);

    // Calculate progress to next rank
    double progress = 1.0;
    double nextTarget = currentRank.maxSales;
    if (currentRank != RealtorRank.diamond) {
      final range = currentRank.maxSales - currentRank.minSales;
      progress = ((personalSales - currentRank.minSales) / range).clamp(0.0, 1.0);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── 1. RANK STATUS & COMMISSION ACCELERATOR CARD ──
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [const Color(0xFF0F172A), const Color(0xFF1E293B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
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
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: currentRank.color.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(currentRank.icon, color: currentRank.color, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(currentRank.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                          Text(currentRank.subtitle, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: currentRank.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: currentRank.color.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      '${currentRank.directCommissionPct}% COMM',
                      style: TextStyle(color: currentRank.color, fontWeight: FontWeight.w900, fontSize: 11),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Progress Bar to Next Rank
              if (currentRank != RealtorRank.diamond) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Progress to Next Tier (${(progress * 100).toInt()}%)', style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5)),
                    Text(currency.format(nextTarget), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.white12,
                  color: currentRank.color,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
              const SizedBox(height: 16),

              // Multi-Tier Overrides Perk
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.people_alt_rounded, color: Color(0xFF38BDF8), size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Team Downline Override: ${currentRank.downlineOverridePct}% on every deal closed by realtors you recruit.',
                        style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // ── 2. RECRUITMENT DOWNLINE & TEAM REFERRAL LINK ──
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.groups_rounded, color: AppColors.accent, size: 20),
                      const SizedBox(width: 8),
                      Text('REALTOR NETWORK RECRUITMENT', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary)),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: AppColors.successLight, borderRadius: BorderRadius.circular(6)),
                    child: const Text('2-TIER OVERRIDE', style: TextStyle(color: AppColors.successDark, fontSize: 9.5, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Share your sponsor link with other independent realtors. Earn passive override commissions whenever they close a deal.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 14),

              // Recruitment Link Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'https://scalewealthestate.web.app/#/signup?sponsor=$referralCode',
                        style: const TextStyle(fontSize: 11.5, color: AppColors.textPrimary, fontFamily: 'monospace'),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copy Sponsor Link',
                      icon: const Icon(Icons.copy_rounded, color: AppColors.accent, size: 18),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: 'https://scalewealthestate.web.app/#/signup?sponsor=$referralCode'));
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Realtor sponsor link copied to clipboard!')));
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // ── 3. MONTHLY AGENCY TOP 5 LEADERBOARD ──
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.emoji_events_rounded, color: Color(0xFFF59E0B), size: 20),
                      const SizedBox(width: 8),
                      Text('MONTHLY TOP REALTORS LEADERBOARD', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary)),
                    ],
                  ),
                  const Text('THIS MONTH', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textTertiary)),
                ],
              ),
              const SizedBox(height: 14),

              _buildLeaderboardRow(1, 'Chief Emeka O.', '₦180,000,000 (4 Deals)', RealtorRank.diamond),
              const Divider(height: 16),
              _buildLeaderboardRow(2, 'Ambassador Blessing T.', '₦95,000,000 (2 Deals)', RealtorRank.gold),
              const Divider(height: 16),
              _buildLeaderboardRow(3, 'Engr. Dapo A.', '₦60,000,000 (2 Deals)', RealtorRank.gold),
              const Divider(height: 16),
              _buildLeaderboardRow(4, 'Mrs. Folashade B.', '₦30,000,000 (1 Deal)', RealtorRank.silver),
              const Divider(height: 16),
              _buildLeaderboardRow(5, 'Kelvin Eze', '₦18,000,000 (1 Deal)', RealtorRank.bronze),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLeaderboardRow(int rank, String name, String volume, RealtorRank realtorRank) {
    Color medalColor;
    if (rank == 1) {
      medalColor = const Color(0xFFF59E0B);
    } else if (rank == 2) {
      medalColor = const Color(0xFF94A3B8);
    } else if (rank == 3) {
      medalColor = const Color(0xFFCD7F32);
    } else {
      medalColor = AppColors.textTertiary;
    }

    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: medalColor.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              '$rank',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11, color: medalColor),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary)),
              Text(volume, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: realtorRank.color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            realtorRank.title.split(' ')[0],
            style: TextStyle(color: realtorRank.color, fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
