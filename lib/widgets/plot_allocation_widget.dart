import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';

enum PlotStatus {
  available('Available', Color(0xFF059669), Color(0xFFECFDF5)),
  reserved('Reserved (Hold)', Color(0xFFD97706), Color(0xFFFFFBEB)),
  sold('Sold Out', Color(0xFFDC2626), Color(0xFFFEF2F2));

  final String label;
  final Color color;
  final Color bg;

  const PlotStatus(this.label, this.color, this.bg);
}

class EstatePlot {
  final int number;
  final String block;
  final String sizeSqm;
  PlotStatus status;
  String? reservedBy;
  DateTime? reservedUntil;

  EstatePlot({
    required this.number,
    required this.block,
    this.sizeSqm = '500 SQM',
    this.status = PlotStatus.available,
    this.reservedBy,
    this.reservedUntil,
  });
}

class PlotAllocationWidget extends StatefulWidget {
  final String propertyTitle;
  final double basePrice;
  final bool isPublic;
  final Function(EstatePlot plot)? onPlotReserved;

  const PlotAllocationWidget({
    super.key,
    required this.propertyTitle,
    required this.basePrice,
    this.isPublic = false,
    this.onPlotReserved,
  });

  @override
  State<PlotAllocationWidget> createState() => _PlotAllocationWidgetState();
}

class _PlotAllocationWidgetState extends State<PlotAllocationWidget> {
  late List<EstatePlot> _plots;
  String _selectedBlock = 'Block A';
  final List<String> _blocks = ['Block A', 'Block B', 'Block C'];

  @override
  void initState() {
    super.initState();
    _generatePlots();
  }

  void _generatePlots() {
    _plots = [];
    // Generate deterministic 48 plots across 3 blocks
    for (int b = 0; b < _blocks.length; b++) {
      final blockName = _blocks[b];
      for (int i = 1; i <= 16; i++) {
        final plotNum = (b * 16) + i;
        PlotStatus status = PlotStatus.available;

        // Populate realistic distribution: mostly available, some sold/reserved
        if (plotNum % 7 == 0 || plotNum == 3 || plotNum == 18) {
          status = PlotStatus.sold;
        } else if (plotNum % 5 == 0 || plotNum == 9) {
          status = PlotStatus.reserved;
        }

        _plots.add(EstatePlot(
          number: plotNum,
          block: blockName,
          sizeSqm: plotNum % 4 == 0 ? '1,000 SQM (Commercial)' : (plotNum % 2 == 0 ? '300 SQM' : '500 SQM'),
          status: status,
          reservedBy: status == PlotStatus.reserved ? 'Investor Hold' : null,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0);
    final blockPlots = _plots.where((p) => p.block == _selectedBlock).toList();

    final availableCount = _plots.where((p) => p.status == PlotStatus.available).length;
    final reservedCount = _plots.where((p) => p.status == PlotStatus.reserved).length;
    final soldCount = _plots.where((p) => p.status == PlotStatus.sold).length;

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
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.grid_view_rounded, color: AppColors.accent, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'INTERACTIVE ESTATE PLOT LAYOUT',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w900, fontSize: 13, color: AppColors.textPrimary, letterSpacing: 0.5),
                      ),
                      const Text(
                        'Live inventory map — click any green plot to reserve.',
                        style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Status Counters Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatusLegend('Available ($availableCount)', PlotStatus.available),
                _buildStatusLegend('Reserved ($reservedCount)', PlotStatus.reserved),
                _buildStatusLegend('Sold Out ($soldCount)', PlotStatus.sold),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Block Selector Tabs
          Row(
            children: _blocks.map((b) {
              final isSelected = _selectedBlock == b;
              return Expanded(
                child: InkWell(
                  onTap: () => setState(() => _selectedBlock = b),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.accent : Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: isSelected ? AppColors.accent : AppColors.border),
                    ),
                    child: Center(
                      child: Text(
                        b,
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

          // Interactive 4x4 Grid of Plots
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: blockPlots.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              childAspectRatio: 1.2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemBuilder: (context, index) {
              final plot = blockPlots[index];
              return InkWell(
                onTap: () => _handlePlotClick(context, plot, currency),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  decoration: BoxDecoration(
                    color: plot.status.bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: plot.status.color, width: 1.5),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Plot ${plot.number}',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          color: plot.status.color,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        plot.sizeSqm.contains('1,000') ? '1,000 SQM' : (plot.sizeSqm.contains('300') ? '300 SQM' : '500 SQM'),
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: plot.status.color.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatusLegend(String label, PlotStatus status) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: status.color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
      ],
    );
  }

  void _handlePlotClick(BuildContext context, EstatePlot plot, NumberFormat currency) {
    final plotPrice = plot.sizeSqm.contains('1,000')
        ? widget.basePrice * 2.1
        : (plot.sizeSqm.contains('300') ? widget.basePrice * 0.65 : widget.basePrice);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: plot.status.bg, borderRadius: BorderRadius.circular(8)),
              child: Icon(Icons.pin_drop_rounded, color: plot.status.color, size: 22),
            ),
            const SizedBox(width: 10),
            Text('Plot ${plot.number} (${plot.block})', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('Estate:', widget.propertyTitle),
            _buildDetailRow('Size:', plot.sizeSqm),
            _buildDetailRow('Plot Price:', currency.format(plotPrice)),
            _buildDetailRow('Status:', plot.status.label),
            if (plot.reservedBy != null) _buildDetailRow('Held By:', plot.reservedBy!),
            const SizedBox(height: 12),
            if (plot.status == PlotStatus.available)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFECFDF5), borderRadius: BorderRadius.circular(8)),
                child: const Row(
                  children: [
                    Icon(Icons.lock_clock_rounded, size: 16, color: Color(0xFF059669)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Locking this plot places a 48-hour reservation hold to prevent double-selling.',
                        style: TextStyle(fontSize: 11, color: Color(0xFF065F46)),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          if (plot.status == PlotStatus.available)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: Colors.white),
              icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
              label: const Text('Lock 48-Hour Reservation'),
              onPressed: () {
                setState(() {
                  plot.status = PlotStatus.reserved;
                  plot.reservedBy = 'Your Lead Reservation';
                });
                Navigator.pop(ctx);
                widget.onPlotReserved?.call(plot);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('🎉 Plot ${plot.number} (${plot.block}) locked successfully on 48-hr hold!'),
                    backgroundColor: AppColors.success,
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}
