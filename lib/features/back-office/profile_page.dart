import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/models/comp_status.dart';
import '../../core/services/firebase_service.dart';
import '../../core/models/hazard.dart';
import '../../core/theme/app_theme.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => ProfilePageState();
}

class ProfilePageState extends State<ProfilePage> {
  String _selectedFileFilter = 'All';
  bool _iotSectionExpanded = true;
  final User? _user = FirebaseAuth.instance.currentUser;
  Map<String, dynamic> _userProfile = {};

  final DatabaseReference _hazardsRef = DatabaseService.mapApiDb('hazards');
  final DatabaseReference _filesRef = DatabaseService.mapApiDb('reports_audit');

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    final user = _user;
    if (user == null) return;
    try {
      final snapshot = await DatabaseService.mapApiDb(
        'users/${user.uid}',
      ).get();
      if (!mounted) return;
      if (snapshot.exists && snapshot.value is Map) {
        setState(
          () => _userProfile = Map<String, dynamic>.from(snapshot.value as Map),
        );
      }
    } catch (_) {
      // Keep authenticated identity
    }
  }

  // Display user name or fallback to formatted name from email
  String get _displayName {
    final rawName =
        (_userProfile['display_name'] ??
                _userProfile['name'] ??
                _userProfile['full_name'] ??
                _user?.displayName ??
                '')
            .toString()
            .trim();

    if (rawName.isNotEmpty) return rawName;

    final email = _user?.email ?? '';
    if (email.contains('@')) {
      final namePart = email.split('@').first;
      return namePart
          .replaceAll(RegExp(r'[._\-]'), ' ')
          .split(' ')
          .map(
            (str) => str.isNotEmpty
                ? '${str[0].toUpperCase()}${str.substring(1)}'
                : '',
          )
          .join(' ');
    }

    return 'User';
  }

  String get _userRole =>
      (_userProfile['role'] ?? 'onsite_worker').toString().toLowerCase();

  Set<String> get _userIdentifiers =>
      {
            _user?.uid,
            _user?.email,
            _user?.displayName,
            _userProfile['display_name']?.toString(),
            _userProfile['name']?.toString(),
            _userProfile['full_name']?.toString(),
          }
          .whereType<String>()
          .map((value) => value.trim().toLowerCase())
          .where((value) => value.isNotEmpty)
          .toSet();

  String _formatTimestamp(dynamic value) {
    final milliseconds = value is num
        ? value.toInt()
        : int.tryParse(value?.toString() ?? '');
    if (milliseconds == null || milliseconds <= 0) return '-';
    return DateFormat(
      'yyyy-MM-dd HH:mm',
    ).format(DateTime.fromMillisecondsSinceEpoch(milliseconds));
  }

  Future<void> _handleSignOut() async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(
          'Confirm Sign Out',
          style: TextStyle(color: context.appText, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Are you sure you want to sign out of your session?',
          style: TextStyle(color: context.appMutedText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(color: context.appMutedText),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: SeverityColors.critical,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Sign Out',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (shouldSignOut == true) {
      await FirebaseAuth.instance.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = _userRole == 'backdoor_admin';
    final themeController = AppThemeController.instance;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: StreamBuilder<DatabaseEvent>(
          stream: _hazardsRef.onValue,
          builder: (context, hazardSnapshot) {
            int activeCount = 0;
            int fixedCount = 0;
            int highSevCount = 0;
            final reviewProjects = <Hazard>[];
            final unassignedProjects = <Hazard>[];
            final workerProjects = <Hazard>[];
            final rawHazards = hazardSnapshot.data?.snapshot.value;

            if (rawHazards is Map) {
              rawHazards.forEach((key, value) {
                if (value is Map) {
                  final hazard = Hazard.fromMap(key.toString(), value);
                  final status = (value['status'] ?? '').toString();
                  final assignedTo = (value['assigned_to'] ?? '')
                      .toString()
                      .trim()
                      .toLowerCase();

                  if (status == 'resolved') {
                    fixedCount++;
                  } else if (status == 'pending' ||
                      status == 'in_progress' ||
                      status == 'active' ||
                      status == 'waiting_approval') {
                    activeCount++;
                  }

                  if (hazard.severity.toLowerCase() == 'serious' ||
                      hazard.severity.toLowerCase() == 'critical') {
                    highSevCount++;
                  }

                  if (isAdmin) {
                    if (status == 'waiting_approval') {
                      reviewProjects.add(hazard);
                    } else if (assignedTo.isEmpty && status != 'resolved') {
                      unassignedProjects.add(hazard);
                    }
                  } else {
                    if (_userIdentifiers.contains(assignedTo) &&
                        status != 'resolved') {
                      workerProjects.add(hazard);
                    }
                  }
                }
              });
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                SizedBox(
                  height: 48,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ShaderMask(
                            blendMode: BlendMode.srcIn,
                            shaderCallback: (bounds) => const LinearGradient(
                              colors: [
                                AppBrandColors.purple,
                                AppBrandColors.magenta,
                              ],
                            ).createShader(bounds),
                            child: const Text(
                              'Profile',
                              style: TextStyle(
                                fontSize: 27,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Container(
                            width: 38,
                            height: 2,
                            margin: const EdgeInsets.only(top: 3),
                            decoration: BoxDecoration(
                              color: AppBrandColors.magenta,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.appSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppBrandColors.blue.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  AppBrandColors.purple,
                                  AppBrandColors.magenta,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: AppBrandColors.purple.withValues(
                                    alpha: 0.22,
                                  ),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.person_rounded,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                if (_userRole.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.appSecondaryAccent
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: context.appSecondaryAccent
                                            .withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: Text(
                                      _userRole.toUpperCase(),
                                      style: TextStyle(
                                        color: context.appText,
                                        fontSize: 10,
                                        letterSpacing: 0.3,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _buildMetricBox(
                            context,
                            '$activeCount',
                            'Active',
                            SeverityColors.active,
                          ),
                          const SizedBox(width: 8),
                          _buildMetricBox(
                            context,
                            '$fixedCount',
                            'Fixed',
                            SeverityColors.fixed,
                          ),
                          const SizedBox(width: 8),
                          _buildMetricBox(
                            context,
                            '$highSevCount',
                            'High-sev',
                            SeverityColors.critical,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                if (isAdmin) ...[
                  _buildProjectSectionHeading(context, 'PROJECTS TO REVIEW'),
                  const SizedBox(height: 8),
                  reviewProjects.isEmpty
                      ? _buildEmptySectionCard(
                          context,
                          'No tickets waiting for approval',
                        )
                      : Column(
                          children: reviewProjects
                              .map(
                                (proj) => _buildProjectCard(
                                  context,
                                  proj,
                                  isReview: true,
                                ),
                              )
                              .toList(),
                        ),
                  const SizedBox(height: 20),
                  _buildProjectSectionHeading(context, 'UNASSIGNED TICKETS'),
                  const SizedBox(height: 8),
                  unassignedProjects.isEmpty
                      ? _buildEmptySectionCard(context, 'No unassigned tickets')
                      : Column(
                          children: unassignedProjects
                              .map(
                                (proj) => _buildProjectCard(
                                  context,
                                  proj,
                                  isReview: false,
                                ),
                              )
                              .toList(),
                        ),
                ] else ...[
                  _buildProjectSectionHeading(context, 'MY PROJECTS'),
                  const SizedBox(height: 8),
                  workerProjects.isEmpty
                      ? _buildEmptySectionCard(context, 'No projects assigned')
                      : Column(
                          children: workerProjects
                              .map(
                                (proj) => _buildProjectCard(
                                  context,
                                  proj,
                                  isReview: false,
                                ),
                              )
                              .toList(),
                        ),
                ],

                const SizedBox(height: 12),
                _buildThemeToggle(context, themeController),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'FILES',
                      style: TextStyle(
                        color: context.appMutedText,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
                      ),
                    ),
                    StreamBuilder<DatabaseEvent>(
                      stream: _filesRef.onValue,
                      builder: (context, fileSnap) {
                        int fileCount = 0;
                        final rawFiles = fileSnap.data?.snapshot.value;
                        if (rawFiles is Map) fileCount = rawFiles.length;
                        return Text(
                          '$fileCount saved',
                          style: TextStyle(
                            color: context.appMutedText,
                            fontSize: 12,
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFileChip(context, 'All'),
                      _buildFileChip(context, 'Work Order'),
                      _buildFileChip(context, 'Audit Report'),
                      _buildFileChip(context, 'PDF Report'),
                      _buildFileChip(context, 'CSV Export'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                StreamBuilder<DatabaseEvent>(
                  stream: _filesRef.onValue,
                  builder: (context, fileSnap) {
                    final files = <Map<String, dynamic>>[];
                    final rawFiles = fileSnap.data?.snapshot.value;
                    if (rawFiles is Map) {
                      rawFiles.forEach((key, value) {
                        if (value is Map) {
                          final type = (value['type'] ?? '').toString();
                          if (_selectedFileFilter == 'All' ||
                              type.toLowerCase().contains(
                                _selectedFileFilter.toLowerCase(),
                              )) {
                            files.add({
                              'title': value['title'] ?? key,
                              'type': type,
                              'size': value['size']?.toString() ?? '',
                              'time': _formatTimestamp(value['timestamp']),
                            });
                          }
                        }
                      });
                    }
                    if (files.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'No saved reports or files found.',
                          style: TextStyle(
                            color: context.appMutedText,
                            fontSize: 12,
                          ),
                        ),
                      );
                    }
                    return Column(
                      children: files
                          .map((file) => _buildFileCard(context, file))
                          .toList(),
                    );
                  },
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'DEVICE STATUS & NETWORK',
                      style: TextStyle(
                        color: context.appMutedText,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _iotSectionExpanded = !_iotSectionExpanded;
                        });
                      },
                      child: Row(
                        children: [
                          Icon(
                            _iotSectionExpanded
                                ? Icons.keyboard_arrow_up
                                : Icons.keyboard_arrow_down,
                            color: context.appMutedText,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (_iotSectionExpanded) ...[
                  const SizedBox(height: 10),
                  const DeviceStatusSection(),
                ],

                const SizedBox(height: 32),

                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SeverityColors.critical.withValues(
                        alpha: 0.15,
                      ),
                      foregroundColor: SeverityColors.textFor(
                        'critical',
                        Theme.of(context).brightness,
                      ),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: SeverityColors.critical.withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                    onPressed: _handleSignOut,
                    icon: const Icon(Icons.logout, size: 20),
                    label: const Text(
                      'Sign Out',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildMetricBox(
    BuildContext context,
    String count,
    String label,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.appBorder),
        ),
        child: Column(
          children: [
            Text(
              count,
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(color: context.appMutedText, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeToggle(
    BuildContext context,
    AppThemeController themeController,
  ) {
    Widget segment(ThemeMode mode, IconData icon, String label) {
      final isSelected = themeController.mode == mode;
      return Expanded(
        child: Material(
          color: isSelected ? AppBrandColors.purple : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _changeTheme(context, themeController, mode),
            child: SizedBox(
              height: 28,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 12,
                    color: isSelected ? Colors.white : context.appMutedText,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    label,
                    style: TextStyle(
                      color: isSelected ? Colors.white : context.appMutedText,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      height: 40,
      padding: const EdgeInsets.all(1),
      decoration: BoxDecoration(
        color: context.appSecondaryBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppBrandColors.blue.withValues(alpha: 0.8)),
      ),
      child: Row(
        children: [
          segment(ThemeMode.light, Icons.light_mode_outlined, 'Light'),
          segment(ThemeMode.dark, Icons.dark_mode_outlined, 'Dark'),
        ],
      ),
    );
  }

  Future<void> _changeTheme(
    BuildContext context,
    AppThemeController themeController,
    ThemeMode mode,
  ) async {
    try {
      await themeController.setMode(mode);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save theme setting: $error')),
      );
    }
  }

  Widget _buildProjectSectionHeading(BuildContext context, String title) {
    return Text(
      title,
      style: TextStyle(
        color: context.appMutedText,
        fontSize: 11,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.1,
      ),
    );
  }

  Widget _buildEmptySectionCard(BuildContext context, String message) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.appBorder),
      ),
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inbox_outlined,
              color: context.appPrimaryAccent.withValues(alpha: 0.8),
              size: 18,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(color: context.appMutedText, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProjectCard(
    BuildContext context,
    Hazard proj, {
    required bool isReview,
  }) {
    return AppHoverOutline(
      margin: const EdgeInsets.only(bottom: 10),
      borderColor: isReview
          ? context.appHighlightBorder
          : context.appSecondaryBorder,
      important: isReview,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.appSurface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    proj.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${proj.locationName} • ${proj.assignedTo.isEmpty
                        ? "Unassigned"
                        : proj.assignedToName.isNotEmpty
                        ? proj.assignedToName
                        : proj.assignedTo}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: context.appMutedText, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isReview
                    ? context.appHighlight.withValues(alpha: 0.2)
                    : context.appSecondaryAccent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                isReview
                    ? 'Needs Review'
                    : '${proj.priorityScore?.toString() ?? '-'}/100',
                style: TextStyle(
                  color: context.appText,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFileChip(BuildContext context, String label) {
    final isSelected = _selectedFileFilter == label;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        selectedColor: Theme.of(context).colorScheme.primary,
        backgroundColor: context.appSurface,
        labelStyle: TextStyle(
          color: isSelected
              ? Theme.of(context).colorScheme.onPrimary
              : context.appMutedText,
          fontSize: 12,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isSelected
                ? context.appPrimaryAccent
                : context.appSecondaryBorder,
            width: isSelected ? 2 : 1,
          ),
        ),
        onSelected: (val) {
          setState(() {
            _selectedFileFilter = label;
          });
        },
      ),
    );
  }

  Widget _buildFileCard(BuildContext context, Map<String, dynamic> file) {
    return AppHoverOutline(
      margin: const EdgeInsets.only(bottom: 10),
      borderColor: context.appSecondaryBorder,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.appSurface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: context.appSecondaryAccent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.insert_drive_file,
                color: context.appSecondaryAccent,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    file['title'].toString(),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: context.appSecondaryAccent.withValues(
                            alpha: 0.2,
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          file['type'].toString().isEmpty
                              ? '-'
                              : file['type'].toString(),
                          style: TextStyle(
                            color: context.appText,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (file['size'].toString().isNotEmpty ||
                          file['time'].toString().isNotEmpty)
                        Text(
                          [file['size'], file['time']]
                              .where((value) => value.toString().isNotEmpty)
                              .join(' • '),
                          style: TextStyle(
                            color: context.appMutedText,
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
