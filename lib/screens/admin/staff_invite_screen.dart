import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/core/enums/enums.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/attendance_provider.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/services/supabase_service.dart';

final companyStaffListProvider = FutureProvider.autoDispose<List<Profile>>((ref) async {
  final authState = ref.watch(authProvider);
  final companyId = authState.profile?.companyId;
  if (companyId == null) return [];
  final service = ref.watch(supabaseServiceProvider);
  return service.getCompanyStaff(companyId);
});

class StaffInviteScreen extends ConsumerStatefulWidget {
  const StaffInviteScreen({super.key});

  @override
  ConsumerState<StaffInviteScreen> createState() => _StaffInviteScreenState();
}

class _StaffInviteScreenState extends ConsumerState<StaffInviteScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Invite Form State
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  UserRole _selectedRole = UserRole.marketer;
  bool _isSaving = false;
  bool _success = false;
  String _tempPassword = '';

  // Attendance Date State
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleInvite() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final authState = ref.read(authProvider);
    final companyId = authState.profile?.companyId;

    if (companyId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: No active agency found for your profile.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final supabaseService = ref.read(supabaseServiceProvider);
      final result = await supabaseService.inviteStaff(
        email: _emailController.text.trim().toLowerCase(),
        phone: _phoneController.text.trim(),
        fullName: _nameController.text.trim(),
        role: _selectedRole,
        companyId: companyId,
      );

      ref.invalidate(companyStaffListProvider);

      setState(() {
        _isSaving = false;
        _success = true;
        _tempPassword = result.tempPassword;
      });
    } catch (e) {
      setState(() => _isSaving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to invite staff: ${e.toString()}'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _copyCredentials() {
    final email = _emailController.text.trim().toLowerCase();
    final text = 'Login Credentials for ${_nameController.text.trim()}:\n'
        'Email: $email\n'
        'Password: $_tempPassword\n\n'
        'Please change your password after first login.';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Login credentials copied to clipboard!'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showStaffHistoryModal(Profile staff) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _StaffAttendanceHistoryModal(staff: staff),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Staff & Attendance Hub',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: AppColors.surface,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(icon: Icon(Icons.people_outline_rounded, size: 20), text: 'Staff Directory & Invite'),
            Tab(icon: Icon(Icons.timer_outlined, size: 20), text: 'Attendance & Monitoring'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildStaffManagementTab(),
          _buildAttendanceMonitoringTab(),
        ],
      ),
    );
  }

  // ==============================================================================
  // TAB 1: STAFF DIRECTORY & INVITE
  // ==============================================================================

  Widget _buildStaffManagementTab() {
    final staffAsync = ref.watch(companyStaffListProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_success) ...[
            _buildSuccessCard(),
            const SizedBox(height: 24),
          ] else ...[
            _buildInviteFormCard(),
            const SizedBox(height: 28),
          ],

          // Staff List Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Agency Staff Directory',
                style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              IconButton(
                icon: const Icon(Icons.refresh_rounded, size: 20, color: AppColors.primary),
                tooltip: 'Refresh Staff',
                onPressed: () => ref.invalidate(companyStaffListProvider),
              ),
            ],
          ),
          const SizedBox(height: 12),

          staffAsync.when(
            loading: () => const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator())),
            error: (err, _) => Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
              child: Text('Error loading staff: $err', style: const TextStyle(color: AppColors.error)),
            ),
            data: (staffList) {
              if (staffList.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Center(
                    child: Text('No staff members registered yet. Invite your first team member above!'),
                  ),
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: staffList.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final staff = staffList[index];
                  return Card(
                    color: AppColors.surface,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: AppColors.border),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                        child: Text(
                          (staff.fullName?.isNotEmpty == true) ? staff.fullName![0].toUpperCase() : 'S',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                      ),
                      title: Row(
                        children: [
                          Flexible(
                            child: Text(
                              staff.fullName ?? 'Staff Member',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: staff.role == UserRole.manager
                                  ? Colors.purple.withValues(alpha: 0.1)
                                  : AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              staff.role.label,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: staff.role == UserRole.manager ? Colors.purple : AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      subtitle: Text(
                        '${staff.email} • ${staff.phone ?? 'No Phone'}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.history_rounded, color: AppColors.accent),
                        tooltip: 'View Attendance Timesheet',
                        onPressed: () => _showStaffHistoryModal(staff),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildInviteFormCard() {
    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.person_add_alt_1_rounded, color: AppColors.primary, size: 22),
                  const SizedBox(width: 10),
                  Text(
                    'Invite New Staff Member',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: _inputDecoration(label: 'Full Name', icon: Icons.person_outline),
                validator: (value) => (value == null || value.trim().isEmpty) ? 'Enter full name' : null,
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: _inputDecoration(label: 'Email Address', icon: Icons.email_outlined),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return 'Enter email address';
                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value.trim())) {
                    return 'Enter a valid email address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: _inputDecoration(label: 'Phone Number', icon: Icons.phone_outlined),
                validator: (value) => (value == null || value.trim().isEmpty) ? 'Enter phone number' : null,
              ),
              const SizedBox(height: 14),

              DropdownButtonFormField<UserRole>(
                value: _selectedRole,
                decoration: _inputDecoration(label: 'Access Role', icon: Icons.badge_outlined),
                items: const [
                  DropdownMenuItem(value: UserRole.manager, child: Text('Manager (Team Supervisor)')),
                  DropdownMenuItem(value: UserRole.marketer, child: Text('Marketer / Agent (Salesperson)')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _selectedRole = val);
                },
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: _isSaving
                    ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                    : ElevatedButton(
                        onPressed: _handleInvite,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        child: const Text('Create Staff Account & Generate Credentials', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuccessCard() {
    final email = _emailController.text.trim().toLowerCase();
    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.accent, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 48),
            ),
            const SizedBox(height: 16),
            Text(
              'Staff Account Created!',
              style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              '${_nameController.text.trim()} is now registered as a ${_selectedRole.label}.',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),

            _credentialRow('Email', email, Icons.email_outlined),
            const SizedBox(height: 12),
            _credentialRow('Temporary Password', _tempPassword, Icons.lock_outline_rounded),
            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _copyCredentials,
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copy Credentials', style: TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _success = false;
                      _nameController.clear();
                      _emailController.clear();
                      _phoneController.clear();
                    });
                  },
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Invite Another'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==============================================================================
  // TAB 2: ATTENDANCE & REAL-TIME MONITORING
  // ==============================================================================

  Widget _buildAttendanceMonitoringTab() {
    final attendanceAsync = ref.watch(companyAttendanceForDateProvider(_selectedDate));
    final staffAsync = ref.watch(companyStaffListProvider);
    final isToday = DateFormat('yyyy-MM-dd').format(_selectedDate) == DateFormat('yyyy-MM-dd').format(DateTime.now());

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── DATE NAVIGATOR BAR ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded, size: 24),
                  onPressed: () {
                    setState(() => _selectedDate = _selectedDate.subtract(const Duration(days: 1)));
                  },
                ),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate,
                      firstDate: DateTime(2025, 1, 1),
                      lastDate: DateTime.now().add(const Duration(days: 1)),
                    );
                    if (picked != null) {
                      setState(() => _selectedDate = picked);
                    }
                  },
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded, size: 16, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text(
                        DateFormat('EEEE, MMM d, yyyy').format(_selectedDate),
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                      ),
                      if (isToday) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('Today', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF047857))),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded, size: 24),
                  onPressed: isToday
                      ? null
                      : () {
                          setState(() => _selectedDate = _selectedDate.add(const Duration(days: 1)));
                        },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── KPI CARDS & ROSTER ──
          attendanceAsync.when(
            loading: () => const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator())),
            error: (err, _) => Text('Error loading attendance: $err', style: const TextStyle(color: AppColors.error)),
            data: (records) {
              final activeCount = records.where((r) => r.isClockedIn).length;
              final onFieldCount = records.where((r) => r.workMode == 'field').length;
              final lateCount = records.where((r) => r.isLate).length;

              final totalStaff = staffAsync.value?.length ?? 0;
              final clockedInUserIds = records.map((r) => r.userId).toSet();
              final absentCount = (totalStaff > clockedInUserIds.length) ? (totalStaff - clockedInUserIds.length) : 0;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 4 Top KPI Cards
                  Row(
                    children: [
                      _buildKpiCard('🟢 Clocked In', '$activeCount', 'Active on duty', const Color(0xFF10B981)),
                      const SizedBox(width: 12),
                      _buildKpiCard('🚗 On Field', '$onFieldCount', 'Inspections', const Color(0xFF3B82F6)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _buildKpiCard('⏰ Late Arrival', '$lateCount', '> 9:00 AM cutoff', const Color(0xFFF59E0B)),
                      const SizedBox(width: 12),
                      _buildKpiCard('🔴 Absent', '$absentCount', 'No log recorded', const Color(0xFFEF4444)),
                    ],
                  ),
                  const SizedBox(height: 28),

                  // Section Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Live Staff Duty Roster (${records.length} Sessions)',
                        style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded, size: 20, color: AppColors.primary),
                        onPressed: () => ref.invalidate(companyAttendanceForDateProvider(_selectedDate)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (records.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.event_busy_rounded, size: 40, color: AppColors.textTertiary),
                          const SizedBox(height: 12),
                          Text('No attendance records logged for this date.', style: TextStyle(color: AppColors.textSecondary)),
                        ],
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: records.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final record = records[index];
                        return _buildAttendanceRosterCard(record);
                      },
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildKpiCard(String title, String value, String subtitle, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.3)),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 6),
            Text(value, style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _buildAttendanceRosterCard(AttendanceRecord record) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: record.isClockedIn ? const Color(0xFF10B981).withValues(alpha: 0.4) : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: record.isClockedIn
                        ? const Color(0xFF10B981).withValues(alpha: 0.15)
                        : AppColors.primary.withValues(alpha: 0.1),
                    child: Text(
                      (record.staffName?.isNotEmpty == true) ? record.staffName![0].toUpperCase() : 'S',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: record.isClockedIn ? const Color(0xFF047857) : AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.staffName ?? 'Staff Member',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                      ),
                      Text(
                        record.staffRole?.toUpperCase() ?? 'MARKETER',
                        style: const TextStyle(fontSize: 10.5, color: AppColors.textTertiary, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ],
              ),
              if (record.isClockedIn)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.circle, color: Color(0xFF10B981), size: 8),
                      SizedBox(width: 4),
                      Text('ACTIVE NOW', style: TextStyle(color: Color(0xFF047857), fontWeight: FontWeight.bold, fontSize: 10.5)),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('Shift Ended', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold, fontSize: 10.5)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),

          // Work mode & Late Pill
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  record.workModeLabel,
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.primary),
                ),
              ),
              if (record.isLate)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    '⏰ Late Arrival (>9:00 AM)',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.warningDark),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Timestamps row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Clock In: ${record.formattedClockIn}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              Text('Clock Out: ${record.formattedClockOut}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              Text('Duration: ${record.durationFormatted}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            ],
          ),

          // Accomplishment Notes
          if (record.notes != null && record.notes!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Daily Accomplishment Summary:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                  const SizedBox(height: 4),
                  Text(record.notes!, style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, height: 1.4)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _credentialRow(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.textTertiary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textTertiary, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 15, color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({required String label, required IconData icon}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: AppColors.textTertiary),
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.accent, width: 1.5)),
    );
  }
}

/// 30-Day Staff Attendance History Timesheet Modal
class _StaffAttendanceHistoryModal extends ConsumerWidget {
  final Profile staff;
  const _StaffAttendanceHistoryModal({required this.staff});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(staffAttendanceHistoryProvider(staff.id));

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${staff.fullName ?? 'Staff Member'} — Timesheet Log',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                  ),
                  Text('${staff.email} • 30-Day Attendance History', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
              IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
            ],
          ),
          const Divider(height: 24),

          Expanded(
            child: historyAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Text('Error: $err', style: const TextStyle(color: AppColors.error)),
              data: (records) {
                if (records.isEmpty) {
                  return const Center(child: Text('No attendance history found for this staff member.'));
                }

                final lateCount = records.where((r) => r.isLate).length;
                final totalHours = (records.fold<int>(0, (sum, r) => sum + r.totalMinutes) / 60).toStringAsFixed(1);

                return Column(
                  children: [
                    // Summary pills
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(10)),
                            child: Column(
                              children: [
                                const Text('Total Logged Hours', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                const SizedBox(height: 4),
                                Text('${totalHours}h', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: lateCount > 0 ? AppColors.warning.withValues(alpha: 0.15) : const Color(0xFF10B981).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              children: [
                                const Text('Punctuality Record', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                const SizedBox(height: 4),
                                Text(
                                  lateCount > 0 ? '$lateCount Late Shifts' : '100% Punctual',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: lateCount > 0 ? AppColors.warningDark : const Color(0xFF047857),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Expanded(
                      child: ListView.separated(
                        itemCount: records.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final r = records[index];
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceVariant.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      DateFormat('EEE, MMM d, yyyy').format(DateTime.tryParse(r.workDate) ?? DateTime.now()),
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                    ),
                                    if (r.isLate)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(color: AppColors.warning.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(4)),
                                        child: const Text('Late', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.warningDark)),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${r.workModeLabel} • ${r.formattedClockIn} – ${r.formattedClockOut} (${r.durationFormatted})',
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                                if (r.notes != null && r.notes!.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text('“${r.notes}”', style: const TextStyle(fontSize: 11.5, fontStyle: FontStyle.italic, color: AppColors.textPrimary)),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
