import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/models/property.dart';

class PropertyComparisonDialog extends StatelessWidget {
  final List<Property> properties;

  const PropertyComparisonDialog({
    super.key,
    required this.properties,
  });

  static void show(BuildContext context, List<Property> selectedProperties) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => PropertyComparisonDialog(properties: selectedProperties),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0);

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Property Comparison',
                      style: GoogleFonts.outfit(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Comparing ${properties.length} properties side-by-side',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Comparison Table Body
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Attribute Labels Column
                    SizedBox(
                      width: 140,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 180), // Image spacer
                          _buildLabelRow('Price'),
                          _buildLabelRow('Property Type'),
                          _buildLabelRow('Location'),
                          _buildLabelRow('Bedrooms'),
                          _buildLabelRow('Bathrooms'),
                          _buildLabelRow('Land Size'),
                          _buildLabelRow('Building Size'),
                          _buildLabelRow('Parking'),
                          _buildLabelRow('Year Built'),
                          _buildLabelRow('Amenities'),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Property Columns
                    ...properties.map((property) {
                      return Container(
                        width: 220,
                        margin: const EdgeInsets.only(right: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Property Preview Card
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: property.images.isNotEmpty
                                  ? Image.network(
                                      property.images.first,
                                      height: 110,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Container(
                                        height: 110,
                                        color: AppColors.border,
                                        child: const Icon(Icons.home_work_rounded, size: 36, color: AppColors.textTertiary),
                                      ),
                                    )
                                  : Container(
                                      height: 110,
                                      color: AppColors.border,
                                      child: const Icon(Icons.home_work_rounded, size: 36, color: AppColors.textTertiary),
                                    ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              property.title,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 16),

                            // Compared Values
                            _buildValueRow(currency.format(property.price), isHighlight: true),
                            _buildValueRow(property.propertyType.label),
                            _buildValueRow(property.location ?? 'N/A'),
                            _buildValueRow(property.bedrooms != null ? '${property.bedrooms} Beds' : 'N/A'),
                            _buildValueRow(property.bathrooms != null ? '${property.bathrooms} Baths' : 'N/A'),
                            _buildValueRow(property.landSizeSquareMeters != null ? '${property.landSizeSquareMeters} m²' : 'N/A'),
                            _buildValueRow(property.buildingSizeSquareMeters != null ? '${property.buildingSizeSquareMeters} m²' : 'N/A'),
                            _buildValueRow(property.parkingSpaces != null ? '${property.parkingSpaces} Spaces' : 'N/A'),
                            _buildValueRow(property.yearBuilt != null ? '${property.yearBuilt}' : 'N/A'),
                            _buildValueRow(
                              property.amenities.isEmpty ? 'None listed' : property.amenities.join(', '),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabelRow(String label) {
    return Container(
      height: 48,
      alignment: Alignment.centerLeft,
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textSecondary),
      ),
    );
  }

  Widget _buildValueRow(String value, {bool isHighlight = false}) {
    return Container(
      height: 48,
      alignment: Alignment.centerLeft,
      child: Text(
        value,
        style: TextStyle(
          fontWeight: isHighlight ? FontWeight.bold : FontWeight.w500,
          fontSize: isHighlight ? 14 : 12,
          color: isHighlight ? AppColors.accent : AppColors.textPrimary,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
