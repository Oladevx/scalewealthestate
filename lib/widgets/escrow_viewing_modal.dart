import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/providers/company_provider.dart';
import 'package:scalewealthestate/providers/scalematch_provider.dart';

class EscrowViewingModal extends ConsumerStatefulWidget {
  final HouseRequest request;
  final HouseMatch match;

  const EscrowViewingModal({
    super.key,
    required this.request,
    required this.match,
  });

  @override
  ConsumerState<EscrowViewingModal> createState() => _EscrowViewingModalState();
}

class _EscrowViewingModalState extends ConsumerState<EscrowViewingModal> {
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  String _selectedTimeSlot = '10:00 AM - 11:30 AM';
  final _meetingPointController = TextEditingController(text: 'Estate Main Security Gate');
  bool _agreedToEscrowTerms = true;
  bool _isBooked = false;

  final List<String> _timeSlots = [
    '09:00 AM - 10:30 AM',
    '11:00 AM - 12:30 PM',
    '02:00 PM - 03:30 PM',
    '04:00 PM - 05:30 PM',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF047857).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.shield_rounded, color: Color(0xFF047857), size: 22),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ESCROW-PROTECTED VIEWING',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                      ),
                      const Text(
                        '100% Refund Guarantee If Listing is Misrepresented',
                        style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
              IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
            ],
          ),
          const Divider(height: 20),

          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Property Overview Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.match.propertyTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                        const SizedBox(height: 4),
                        Text(
                          '${widget.match.propertyLocation} • ${widget.match.mandateType.label}',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(widget.match.formattedRent, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF047857))),
                            Text(widget.match.formattedTotalPackage, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  if (_isBooked) ...[
                    // Confirmation View
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF047857).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFF10B981)),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.check_circle_rounded, color: Color(0xFF047857), size: 48),
                          const SizedBox(height: 10),
                          Text(
                            'VIEWING PASS ACTIVATED',
                            style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: const Color(0xFF047857)),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Date: ${DateFormat('EEEE, MMMM d, yyyy').format(_selectedDate)}\nSlot: $_selectedTimeSlot\nMeeting Point: ${_meetingPointController.text}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12.5, color: AppColors.textPrimary, height: 1.5),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFF10B981)),
                            ),
                            child: const Text(
                              '🛡️ ₦2,500 Inspection Guarantee is held safely in ScaleWealth Escrow. If the house is fake or already taken, tap "Reject & Refund" in your dashboard for an instant refund.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 11, color: Color(0xFF065F46), height: 1.3),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    // Viewing Date Picker
                    const Text('Select Preferred Viewing Date:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 30)),
                        );
                        if (picked != null) {
                          setState(() => _selectedDate = picked);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(DateFormat('EEEE, MMMM d, yyyy').format(_selectedDate), style: const TextStyle(fontWeight: FontWeight.w600)),
                            const Icon(Icons.calendar_today_rounded, size: 18, color: AppColors.primary),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Time Slot Picker
                    const Text('Select Time Slot:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _timeSlots.map((slot) {
                        final isSel = _selectedTimeSlot == slot;
                        return ChoiceChip(
                          label: Text(slot, style: TextStyle(fontSize: 12, fontWeight: isSel ? FontWeight.bold : FontWeight.normal)),
                          selected: isSel,
                          selectedColor: AppColors.primary.withValues(alpha: 0.15),
                          onSelected: (_) => setState(() => _selectedTimeSlot = slot),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // Meeting Point
                    const Text('Designated Meeting Point:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _meetingPointController,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        hintText: 'e.g. Estate Security Gate, Landmark Gas Station',
                        prefixIcon: Icon(Icons.meeting_room_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Escrow Guarantee Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.lock_clock_rounded, color: Color(0xFF38BDF8), size: 28),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('₦2,500 Viewing Guarantee', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                                SizedBox(height: 2),
                                Text(
                                  'Held in Escrow until viewing is completed. 1-Tap Refund if house fails description.',
                                  style: TextStyle(color: Colors.white70, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Agreement Checkbox
                    Row(
                      children: [
                        Checkbox(
                          value: _agreedToEscrowTerms,
                          activeColor: AppColors.primary,
                          onChanged: (v) => setState(() => _agreedToEscrowTerms = v ?? false),
                        ),
                        const Expanded(
                          child: Text(
                            'I understand this fee protects me against fake inspection charges and is 100% credited to rent upon lease agreement.',
                            style: TextStyle(fontSize: 11.5, color: AppColors.textPrimary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Confirm Booking Button
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF047857),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.verified_rounded, size: 18),
                        label: const Text('Confirm Escrow Viewing Pass', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        onPressed: () async {
                          final service = ref.read(scaleMatchServiceProvider);
                          final company = ref.read(companyProvider).company;
                          final profile = ref.read(authProvider).profile;

                          await service.bookEscrowViewing(
                            requestId: widget.request.id,
                            matchId: widget.match.id,
                            companyId: company?.id ?? 'demo-company-id',
                            tenantId: profile?.id,
                            agentId: widget.match.agentId,
                            viewingDate: _selectedDate,
                            viewingTime: _selectedTimeSlot,
                            meetingPoint: _meetingPointController.text,
                          );

                          setState(() => _isBooked = true);
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
