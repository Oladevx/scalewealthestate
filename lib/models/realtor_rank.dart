import 'package:flutter/material.dart';

enum RealtorRank {
  bronze(
    'Bronze Associate',
    'Starter Tier',
    Icons.military_tech_rounded,
    Color(0xFFCD7F32),
    0.0,
    10000000.0,
    5.0,
    0.0,
  ),
  silver(
    'Silver Executive',
    'Active Closer',
    Icons.workspace_premium_rounded,
    Color(0xFF94A3B8),
    10000000.0,
    50000000.0,
    6.0,
    0.5,
  ),
  gold(
    'Gold Director',
    'Top Producer',
    Icons.stars_rounded,
    Color(0xFFF59E0B),
    50000000.0,
    150000000.0,
    7.5,
    1.0,
  ),
  diamond(
    'Diamond Ambassador',
    'Elite Agency Partner',
    Icons.diamond_rounded,
    Color(0xFF38BDF8),
    150000000.0,
    double.infinity,
    10.0,
    1.5,
  );

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final double minSales;
  final double maxSales;
  final double directCommissionPct;
  final double downlineOverridePct;

  const RealtorRank(
    this.title,
    this.subtitle,
    this.icon,
    this.color,
    this.minSales,
    this.maxSales,
    this.directCommissionPct,
    this.downlineOverridePct,
  );

  static RealtorRank fromSales(double totalSales) {
    if (totalSales >= 150000000) return RealtorRank.diamond;
    if (totalSales >= 50000000) return RealtorRank.gold;
    if (totalSales >= 10000000) return RealtorRank.silver;
    return RealtorRank.bronze;
  }
}
