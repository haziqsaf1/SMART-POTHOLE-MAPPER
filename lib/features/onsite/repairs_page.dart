import 'dart:io';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/services/firebase_service.dart';
import '../../core/models/hazard.dart';
import '../../core/models/media_item.dart';
import '../../core/theme/app_theme.dart';
import 'package:main_app_spm/core/services/report_generator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:main_app_spm/features/delete_button.dart';

class RepairsPage extends StatefulWidget {
  const RepairsPage({super.key});

  @override
  State<RepairsPage> createState() => _RepairsPageState();
}

class _RepairsPageState extends State<RepairsPage> {
  int _selectedTab = 1;
  String _userRole = '';

  final DatabaseReference _hazardsRef = DatabaseService.mapApiDb('hazards');

  @override
  void initState() {
    super.initState();
    _loadUserRole();
  }

  Future<void> _loadUserRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final snapshot = await DatabaseService.mapApiDb(
        'users/${user.uid}',
      ).get();
      if (snapshot.value is! Map) {
        throw StateError('Your user profile could not be found.');
      }

      final profile = snapshot.value as Map;
      final role = (profile['role'] ?? '').toString().toLowerCase();
      if (!mounted) return;
      setState(() {
        _userRole = role;
        if (role == 'backdoor_admin') _selectedTab = 0;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to verify account role: $error')),
      );
    }
  }

  Color _severityColor(String severity) {
    return SeverityColors.forSeverity(severity);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
              child: StreamBuilder<DatabaseEvent>(
                stream: _hazardsRef.onValue,
                builder: (context, snapshot) {
                  var unassigned = 0;
                  var active = 0;
                  var review = 0;
                  var done = 0;
                  final raw = snapshot.data?.snapshot.value;
                  if (raw is Map) {
                    raw.forEach((key, value) {
                      if (value is Map) {
                        final status = (value['status'] ?? '').toString();
                        final assignedTo = (value['assigned_to'] ?? '')
                            .toString()
                            .trim();
                        if (status == 'resolved') {
                          done++;
                        } else if (status == 'waiting_approval') {
                          review++;
                        } else if (status == 'in_progress' ||
                            status == 'active') {
                          active++;
                        } else if (status == 'pending' && assignedTo.isEmpty) {
                          unassigned++;
                        }
                      }
                    });
                  }
                  return AppPageHeading(
                    title: 'Repair Tickets',
                    subtitle: Text(
                      '$unassigned unassigned • $active active • '
                      '$review to review • $done fixed',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.appMutedText,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                height: 42,
                decoration: BoxDecoration(
                  color: context.appSecondaryBackground,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: context.appBorder),
                ),
                child: Row(
                  children: [
                    _buildSegmentTab(0, 'Unassigned'),
                    _buildSegmentTab(1, 'In Progress'),
                    _buildSegmentTab(2, 'To Review'),
                    _buildSegmentTab(3, 'Fixed'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<DatabaseEvent>(
                stream: _hazardsRef.onValue,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Unable to load hazards: ${snapshot.error}',
                        style: TextStyle(
                          color: SeverityColors.textFor(
                            'critical',
                            Theme.of(context).brightness,
                          ),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    );
                  }
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final hazards = <Hazard>[];
                  final raw = snapshot.data?.snapshot.value;
                  if (raw is Map) {
                    raw.forEach((key, value) {
                      if (value is Map) {
                        final hazard = Hazard.fromMap(key.toString(), value);
                        final status = (value['status'] ?? '').toString();

                        if (_selectedTab == 0 &&
                            status == 'pending' &&
                            hazard.assignedTo.trim().isEmpty) {
                          hazards.add(hazard);
                        } else if (_selectedTab == 1 &&
                            (status == 'in_progress' || status == 'active')) {
                          hazards.add(hazard);
                        } else if (_selectedTab == 2 &&
                            status == 'waiting_approval') {
                          hazards.add(hazard);
                        } else if (_selectedTab == 3 && status == 'resolved') {
                          hazards.add(hazard);
                        }
                      }
                    });
                  }

                  hazards.sort(
                    (a, b) =>
                        (b.priorityScore ?? 0).compareTo(a.priorityScore ?? 0),
                  );

                  if (hazards.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.inbox_outlined,
                            color: context.appPrimaryAccent.withValues(
                              alpha: 0.75,
                            ),
                            size: 42,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No tickets in this category',
                            style: TextStyle(
                              color: context.appMutedText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    itemCount: hazards.length,
                    itemBuilder: (context, index) {
                      final hazard = hazards[index];
                      return _buildTicketCard(context, hazard, index + 1);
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

  Widget _buildSegmentTab(int index, String title) {
    final isSelected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _selectedTab = index),
        child: SizedBox(
          height: double.infinity,
          child: Center(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isSelected
                    ? context.appText
                    : context.appMutedText,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 11,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTicketCard(BuildContext context, Hazard hazard, int rank) {
    final isFixed = hazard.status == 'resolved';
    final canAssign =
        _userRole == 'backdoor_admin' &&
        hazard.status == 'pending' &&
        hazard.assignedTo.trim().isEmpty;
    final color = isFixed
        ? SeverityColors.fixed
        : _severityColor(hazard.severity);
    return AppHoverOutline(
      margin: const EdgeInsets.only(bottom: 12),
      borderColor: isFixed ? SeverityColors.fixed : context.appBorder,
      selected: isFixed,
      child: GestureDetector(
        onTap: () => _showDetailModal(context, hazard, rank),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isFixed
                ? SeverityColors.fixed.withValues(alpha: 0.08)
                : Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Text(
                          '#$rank',
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            hazard.title.isEmpty ? hazard.id : hazard.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: color.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      hazard.severity,
                      style: TextStyle(
                        color: SeverityColors.textFor(
                          isFixed ? 'fixed' : hazard.severity,
                          Theme.of(context).brightness,
                        ),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.push_pin, color: context.appHighlight, size: 12),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${hazard.locationName.isEmpty ? '-' : hazard.locationName} • ${_detectionDate(hazard.timestamp)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.appMutedText,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: ((hazard.priorityScore ?? 0) / 100).clamp(0.0, 1.0),
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: context.appBorder),
                    ),
                    child: Row(
                      children: [
                        if (hazard.assignedTo.isNotEmpty) ...[
                          Icon(
                            Icons.person_outline,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            hazard.assignedToName.isNotEmpty
                                ? hazard.assignedToName
                                : hazard.assignedTo,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ] else
                          Text(
                            'Unassigned',
                            style: TextStyle(
                              color: context.appMutedText,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${hazard.priorityScore?.toString() ?? '-'}/100',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      if (canAssign) ...[
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 34),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            visualDensity: VisualDensity.compact,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () => _openAssignDialog(context, hazard),
                          icon: const Icon(Icons.person_add_alt_1, size: 16),
                          label: const Text('Assign'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _detectionDate(int? timestamp) {
    if (timestamp == null || timestamp <= 0) return '-';
    return DateFormat(
      'd MMM yyyy',
    ).format(DateTime.fromMillisecondsSinceEpoch(timestamp));
  }

  void _showDetailModal(BuildContext context, Hazard hazard, int rank) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _RepairDetailSheet(hazard: hazard, rank: rank),
    );
  }
}

class _RepairDetailSheet extends StatefulWidget {
  final Hazard hazard;
  final int rank;
  const _RepairDetailSheet({required this.hazard, required this.rank});

  @override
  State<_RepairDetailSheet> createState() => _RepairDetailSheetState();
}

class _RepairDetailSheetState extends State<_RepairDetailSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  String _userRole = 'onsite_worker';
  String? _userName;
  String? _roleError;
  bool _isRoleLoading = true;
  bool _isUploadingEvidence = false;
  bool _isSubmittingFix = false;
  final List<MediaItem> _progressEvidence = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _progressEvidence.addAll(
      widget.hazard.media.where((item) => item.category == 'progress_evidence'),
    );
    _loadUserRole();
  }

  Future<void> _loadUserRole() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (mounted) setState(() => _isRoleLoading = false);
        return;
      }
      final snapshot = await DatabaseService.mapApiDb(
        'users/${user.uid}',
      ).get();
      final profile = snapshot.value;
      if (profile is! Map) {
        throw StateError('Your user profile could not be found.');
      }
      if (mounted) {
        setState(() {
          _userRole = (profile['role'] ?? '').toString().toLowerCase();
          _userName =
              (profile['name'] ??
                      profile['display_name'] ??
                      profile['full_name'])
                  ?.toString();
          _isRoleLoading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _roleError = 'Unable to verify account role: $error';
          _isRoleLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Set<DateTime> _progressCaptureDates() => _progressEvidence
      .where((item) => item.capturedAt > 0)
      .map(
        (item) => DateUtils.dateOnly(
          DateTime.fromMillisecondsSinceEpoch(item.capturedAt),
        ),
      )
      .toSet();

  bool _hasWorkflowAction(Hazard hazard) {
    if (hazard.status == 'pending' &&
        hazard.assignedTo.trim().isEmpty &&
        _userRole == 'backdoor_admin') {
      return true;
    }
    if (hazard.status == 'in_progress' || hazard.status == 'active') {
      return _userRole == 'onsite_worker';
    }
    return hazard.status == 'waiting_approval' &&
        (_userRole == 'backdoor_admin' || _userRole == 'onsite_worker');
  }

  bool _isAssignedWorker(Hazard hazard) {
    final user = FirebaseAuth.instance.currentUser;
    final assignedTo = hazard.assignedTo.trim().toLowerCase();
    return user != null &&
        assignedTo.isNotEmpty &&
        {
          user.uid.toLowerCase(),
          user.email?.trim().toLowerCase(),
          _userName?.trim().toLowerCase(),
        }.whereType<String>().contains(assignedTo);
  }

  Future<void> _captureProgressPhoto(Hazard hazard) async {
    if (_isUploadingEvidence) return;
    final today = DateUtils.dateOnly(DateTime.now());
    if (_progressCaptureDates().contains(today)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A progress photo has already been captured today.'),
        ),
      );
      return;
    }

    setState(() => _isUploadingEvidence = true);
    try {
      final permission = await Permission.camera.request();
      if (!permission.isGranted) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Camera permission is required for evidence.'),
            action: permission.isPermanentlyDenied
                ? SnackBarAction(label: 'Settings', onPressed: openAppSettings)
                : null,
          ),
        );
        return;
      }

      final photo = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (photo == null) return;

      final capturedAt = DateTime.now().millisecondsSinceEpoch;
      final dateLabel = DateFormat(
        'yyyy-MM-dd HH:mm',
      ).format(DateTime.fromMillisecondsSinceEpoch(capturedAt));
      final media = await DatabaseService().addMediaToHazard(
        hazardId: hazard.id,
        mediaFile: File(photo.path),
        type: 'photo',
        category: 'progress_evidence',
        capturedAt: capturedAt,
        caption: 'Progress evidence captured $dateLabel',
      );
      if (!mounted) return;
      setState(() => _progressEvidence.add(media));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Progress photo uploaded ($dateLabel).')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not capture or upload photo: $error')),
      );
    } finally {
      if (mounted) setState(() => _isUploadingEvidence = false);
    }
  }

  Future<void> _showAssignTicketDialog(BuildContext context, Hazard hazard) =>
      _openAssignDialog(
        context,
        hazard,
        onAssigned: () => Navigator.of(context).pop(),
      );

  @override
  Widget build(BuildContext context) {
    final hazard = widget.hazard;
    final formattedDate = hazard.timestamp != null && hazard.timestamp! > 0
        ? DateFormat(
            'yyyy-MM-dd HH:mm',
          ).format(DateTime.fromMillisecondsSinceEpoch(hazard.timestamp!))
        : '-';

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: context.appBorder),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: SeverityColors.critical,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hazard.title,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                Icons.push_pin,
                                color: context.appHighlight,
                                size: 12,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                hazard.locationName.isEmpty
                                    ? '-'
                                    : hazard.locationName,
                                style: TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // PDF Printing available to BOTH roles
                    IconButton(
                      icon: Icon(
                        Icons.picture_as_pdf,
                        color: context.appSecondaryAccent,
                      ),
                      tooltip: 'Generate PDF Report',
                      onPressed: () async {
                        try {
                          await ReportGenerator.generateAndPrintReport({
                            'status': hazard.status,
                            'device_id': hazard.deviceId,
                            'location_name': hazard.locationName,
                            'severity': hazard.severity,
                            'priority_score': hazard.priorityScore,
                            'depth_cm': hazard.depthCm,
                            'width_cm': hazard.widthCm,
                            'vibration_g': hazard.vibrationG,
                            'media': hazard.media
                                .where((item) => !item.isVideo)
                                .map(
                                  (item) => {
                                    'thumbnail_url': item.thumbnailUrl,
                                    'url': item.url,
                                    'captured_at': item.capturedAt,
                                    'caption': item.caption,
                                  },
                                )
                                .toList(),
                          });
                        } catch (error) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Could not generate PDF report: $error',
                              ),
                            ),
                          );
                        }
                      },
                    ),
                    DeleteHazardButton(hazard: hazard),
                    IconButton(
                      icon: Icon(
                        Icons.close,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TabBar(
                controller: _tabController,
                labelColor: Theme.of(context).colorScheme.primary,
                unselectedLabelColor: Theme.of(
                  context,
                ).colorScheme.onSurfaceVariant,
                indicatorColor: Theme.of(context).colorScheme.primary,
                tabs: const [
                  Tab(text: 'Overview'),
                  Tab(text: 'Work Order ✓'),
                ],
              ),
              Divider(
                height: 1,
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(20),
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            height: 180,
                            color: Theme.of(
                              context,
                            ).colorScheme.surfaceContainerHighest,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                hazard.media.isNotEmpty
                                    ? Image.network(
                                        hazard.media.first.thumbnailUrl,
                                        fit: BoxFit.cover,
                                      )
                                    : Container(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.surfaceContainerHighest,
                                        child: Center(
                                          child: Icon(
                                            Icons.camera_alt,
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.onSurfaceVariant,
                                            size: 48,
                                          ),
                                        ),
                                      ),
                              ],
                            ),
                          ),
                        ),
                        if (_progressEvidence.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Text(
                            'Progress Evidence (${_progressEvidence.length} photos, ${_progressCaptureDates().length}/5 dates)',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _progressEvidence.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 10,
                                  childAspectRatio: 0.9,
                                ),
                            itemBuilder: (context, index) {
                              final evidence = _progressEvidence[index];
                              return Column(
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.network(
                                        evidence.thumbnailUrl,
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    DateFormat('yyyy-MM-dd HH:mm').format(
                                      DateTime.fromMillisecondsSinceEpoch(
                                        evidence.capturedAt,
                                      ),
                                    ),
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: context.appSecondaryBorder,
                            ),
                          ),
                          child: Column(
                            children: [
                              _specRow(
                                context,
                                'GPS LOCATION',
                                '${hazard.latitude?.toStringAsFixed(5) ?? '-'}, ${hazard.longitude?.toStringAsFixed(5) ?? '-'}',
                              ),
                              Divider(
                                color: Theme.of(
                                  context,
                                ).colorScheme.outlineVariant,
                              ),
                              _specRow(
                                context,
                                'ADDRESS',
                                hazard.locationName.isEmpty
                                    ? '-'
                                    : hazard.locationName,
                              ),
                              Divider(
                                color: Theme.of(
                                  context,
                                ).colorScheme.outlineVariant,
                              ),
                              _specRow(
                                context,
                                'DIMENSIONS',
                                '${hazard.widthCm?.toStringAsFixed(0) ?? '-'}cm wide • ${hazard.depthCm?.toStringAsFixed(0) ?? '-'}cm deep',
                              ),
                              Divider(
                                color: Theme.of(
                                  context,
                                ).colorScheme.outlineVariant,
                              ),
                              _specRow(
                                context,
                                'REPORTED BY',
                                hazard.deviceId.isEmpty ? '-' : hazard.deviceId,
                              ),
                              Divider(
                                color: Theme.of(
                                  context,
                                ).colorScheme.outlineVariant,
                              ),
                              _specRow(context, 'DETECTED', formattedDate),
                              Divider(
                                color: Theme.of(
                                  context,
                                ).colorScheme.outlineVariant,
                              ),
                              _specRow(
                                context,
                                'CONFIDENCE',
                                '${hazard.priorityScore?.toString() ?? '-'}%',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: context.appSecondaryBorder,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _specRow(
                                      context,
                                      'ASSIGNED TO',
                                      hazard.assignedTo.isEmpty
                                          ? '-'
                                          : hazard.assignedToName.isNotEmpty
                                          ? hazard.assignedToName
                                          : hazard.assignedTo,
                                    ),
                                    _specRow(
                                      context,
                                      'ASSIGNED AT',
                                      hazard.assignedAt == null ||
                                              hazard.assignedAt! <= 0
                                          ? '-'
                                          : DateFormat(
                                              'yyyy-MM-dd HH:mm',
                                            ).format(
                                              DateTime.fromMillisecondsSinceEpoch(
                                                hazard.assignedAt!,
                                              ),
                                            ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(20),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: context.appSecondaryBorder,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Work Order',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 16),
                              _specRow(
                                context,
                                'PRIORITY SCORE',
                                '${hazard.priorityScore?.toString() ?? '-'} / 100',
                              ),
                              Divider(
                                color: Theme.of(
                                  context,
                                ).colorScheme.outlineVariant,
                              ),
                              _specRow(
                                context,
                                'ASSIGNED ENGINE',
                                hazard.assignedEngine.isEmpty
                                    ? '-'
                                    : hazard.assignedEngine,
                              ),
                              Divider(
                                color: Theme.of(
                                  context,
                                ).colorScheme.outlineVariant,
                              ),
                              _specRow(
                                context,
                                'STATUS',
                                hazard.status.isEmpty ? '-' : hazard.status,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (_isRoleLoading ||
                  _roleError != null ||
                  _hasWorkflowAction(hazard))
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border(
                      top: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                  ),
                  child: _isRoleLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _roleError != null
                      ? Text(
                          _roleError!,
                          style: TextStyle(
                            color: SeverityColors.textFor(
                              'critical',
                              Theme.of(context).brightness,
                            ),
                          ),
                        )
                      : _buildWorkflowButton(context, hazard),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWorkflowButton(BuildContext context, Hazard hazard) {
    if (hazard.status == 'pending' &&
        hazard.assignedTo.trim().isEmpty &&
        _userRole == 'backdoor_admin') {
      return SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton.icon(
          onPressed: () => _showAssignTicketDialog(context, hazard),
          icon: const Icon(Icons.person_add_alt_1),
          label: const Text('Assign'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
          ),
        ),
      );
    }

    if (hazard.status == 'in_progress' || hazard.status == 'active') {
      if (_userRole != 'onsite_worker') return const SizedBox.shrink();
      if (!_isAssignedWorker(hazard)) {
        return Text(
          'This project is assigned to another worker.',
          textAlign: TextAlign.center,
          style: TextStyle(color: context.appMutedText),
        );
      }

      final dates = _progressCaptureDates();
      final todayCaptured = dates.contains(DateUtils.dateOnly(DateTime.now()));
      final hasEnoughEvidence = dates.length >= 5;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Progress photos: ${_progressEvidence.length} photos across ${dates.length}/5 dates',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _isUploadingEvidence || todayCaptured
                  ? null
                  : () => _captureProgressPhoto(hazard),
              icon: _isUploadingEvidence
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.camera_alt),
              label: Text(
                todayCaptured
                    ? 'Photo already captured today'
                    : 'Capture progress photo',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: context.appSecondaryAccent,
                side: BorderSide(color: context.appSecondaryAccent),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: hasEnoughEvidence && !_isSubmittingFix
                  ? () => _submitForReview(context, hazard)
                  : null,
              icon: const Icon(Icons.upload_file),
              label: const Text('Pothole Fixed'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
                foregroundColor: SeverityColors.textFor(
                  'moderate',
                  Theme.of(context).brightness,
                ),
                side: BorderSide(color: context.appHighlight),
              ),
            ),
          ),
        ],
      );
    }

    if (hazard.status == 'waiting_approval') {
      if (_userRole == 'onsite_worker') {
        return Text(
          'Project waiting to be reviewed',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: SeverityColors.textFor(
              'moderate',
              Theme.of(context).brightness,
            ),
          ),
        );
      }
      if (_userRole == 'backdoor_admin') {
        return SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: _isSubmittingFix
                ? null
                : () => _finalizeProject(context, hazard),
            icon: const Icon(Icons.check_circle),
            label: const Text('Mark as Fixed'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
              foregroundColor: SeverityColors.textFor(
                'fixed',
                Theme.of(context).brightness,
              ),
              side: const BorderSide(color: SeverityColors.fixed),
            ),
          ),
        );
      }
    }
    return const SizedBox.shrink();
  }

  Future<void> _submitForReview(BuildContext context, Hazard hazard) async {
    setState(() => _isSubmittingFix = true);
    try {
      await DatabaseService.mapApiDb(
        'hazards/${hazard.id}',
      ).update({'status': 'waiting_approval'});
      if (!context.mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pothole Fixed! Submitted for review.',
            style: TextStyle(color: Theme.of(context).colorScheme.onPrimary),
          ),
          backgroundColor: SeverityColors.moderate,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not submit project for review: $error')),
      );
    } finally {
      if (mounted) setState(() => _isSubmittingFix = false);
    }
  }

  Future<void> _finalizeProject(BuildContext context, Hazard hazard) async {
    setState(() => _isSubmittingFix = true);
    try {
      await DatabaseService.mapApiDb(
        'hazards/${hazard.id}',
      ).update({'status': 'resolved'});
      if (!context.mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Project reviewed & marked as resolved!',
            style: TextStyle(color: Theme.of(context).colorScheme.onPrimary),
          ),
          backgroundColor: SeverityColors.fixed,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not finalize project: $error')),
      );
    } finally {
      if (mounted) setState(() => _isSubmittingFix = false);
    }
  }

  Widget _specRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 11,
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _OnsiteWorker {
  const _OnsiteWorker({required this.uid, required this.name});

  final String uid;
  final String name;
}

Future<void> _openAssignDialog(
  BuildContext context,
  Hazard hazard, {
  VoidCallback? onAssigned,
}) async {
  List<_OnsiteWorker> workers;
  try {
    final snapshot = await DatabaseService.mapApiDb('users').get();
    final raw = snapshot.value;
    workers = [];
    if (raw is Map) {
      raw.forEach((key, value) {
        if (value is! Map ||
            (value['role'] ?? '').toString().toLowerCase() != 'onsite_worker' ||
            value['is_active'] == false) {
          return;
        }
        final email = (value['email'] ?? '').toString().trim();
        final name =
            (value['name'] ??
                    value['display_name'] ??
                    value['full_name'] ??
                    email)
                .toString()
                .trim();
        if (name.isNotEmpty) {
          workers.add(_OnsiteWorker(uid: key.toString(), name: name));
        }
      });
    }
    workers.sort(
      (first, second) =>
          first.name.toLowerCase().compareTo(second.name.toLowerCase()),
    );
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Unable to load onsite workers: $error')),
    );
    return;
  }

  if (!context.mounted) return;
  if (workers.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No active onsite workers are available.')),
    );
    return;
  }

  final messenger = ScaffoldMessenger.of(context);
  _OnsiteWorker? selectedWorker;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text('Assign Project'),
        content: DropdownButtonFormField<_OnsiteWorker>(
          initialValue: selectedWorker,
          dropdownColor: Theme.of(context).colorScheme.surfaceContainer,
          decoration: InputDecoration(
            labelText: 'Onsite worker',
            labelStyle: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            filled: true,
            fillColor: Theme.of(context).colorScheme.surfaceContainer,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
          items: workers
              .map(
                (worker) => DropdownMenuItem(
                  value: worker,
                  child: Text(
                    worker.name,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: (worker) => setDialogState(() => selectedWorker = worker),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
            ),
            onPressed: selectedWorker == null
                ? null
                : () async {
                    final worker = selectedWorker!;
                    try {
                      await DatabaseService.mapApiDb(
                        'hazards/${hazard.id}',
                      ).update({
                        'assigned_to': worker.uid,
                        'assigned_name': worker.name,
                        'assigned_at': ServerValue.timestamp,
                        'status': 'in_progress',
                      });
                      if (!dialogContext.mounted) return;
                      Navigator.pop(dialogContext);
                      onAssigned?.call();
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text('Project assigned to ${worker.name}'),
                        ),
                      );
                    } catch (error) {
                      if (!dialogContext.mounted) return;
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        SnackBar(content: Text('Assignment failed: $error')),
                      );
                    }
                  },
            child: Text(
              'Assign',
              style: TextStyle(color: Theme.of(context).colorScheme.onPrimary),
            ),
          ),
        ],
      ),
    ),
  );
}
