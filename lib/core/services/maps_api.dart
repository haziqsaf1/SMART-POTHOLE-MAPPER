import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'firebase_service.dart';
import '../models/hazard.dart';
import '../theme/app_theme.dart';
import 'package:main_app_spm/features/delete_button.dart';

const _mapPanelLightBackground = Colors.white;

/// Map tab. Reads every child under `hazards/` in the "Map-API" Realtime
/// Database in real time and plots one marker per hazard, colored by
/// severity, plus a blue "My Phone" marker from the device's live GPS.

void fetchMapData() async {
  final ref = DatabaseService.mapApiDb('hazards'); // targets "Map-API" database
  await ref.get();
}

class MapsApiPage extends StatefulWidget {
  const MapsApiPage({super.key});

  @override
  State<MapsApiPage> createState() => _MapsApiPageState();
}

class _MapsApiPageState extends State<MapsApiPage> {
  final DatabaseReference _hazardsRef = DatabaseService.mapApiDb('hazards');

  final MapController _mapController = MapController();

  LatLng? _myPosition;
  StreamSubscription<Position>? _positionSub;
  bool _hasCenteredOnUser = false;

  @override
  void initState() {
    super.initState();
    _startLocationTracking();
  }

  Future<void> _startLocationTracking() async {
    if (_positionSub != null) return;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return; // Map still works, it just won't show "My Phone".
    }

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    _positionSub =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 5,
          ),
        ).listen((position) {
          if (!mounted) return;
          final newPos = LatLng(position.latitude, position.longitude);

          setState(() {
            _myPosition = newPos;
          });

          if (!_hasCenteredOnUser) {
            _hasCenteredOnUser = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _mapController.move(newPos, 16.2);
            });
          }
        });
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  Color _severityColor(String severity) {
    return SeverityColors.forSeverity(severity);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<DatabaseEvent>(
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
                final latitude = hazard.latitude;
                final longitude = hazard.longitude;
                if (latitude != null &&
                    longitude != null &&
                    hazard.status != 'resolved' &&
                    latitude >= -90 &&
                    latitude <= 90 &&
                    longitude >= -180 &&
                    longitude <= 180) {
                  hazards.add(hazard);
                }
              }
            });
          }

          // Sort hazards by highest priority score first
          hazards.sort(
            (a, b) => (b.priorityScore ?? 0).compareTo(a.priorityScore ?? 0),
          );

          final markers = <Marker>[
            for (int i = 0; i < hazards.length; i++)
              Marker(
                point: LatLng(hazards[i].latitude!, hazards[i].longitude!),
                width: 52,
                height: 52,
                child: GestureDetector(
                  onTap: () =>
                      _showHazardDetailSheet(context, hazards[i], i + 1),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Main Hazard Marker Icon
                      Center(
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _severityColor(hazards[i].severity),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: const [
                              BoxShadow(color: Colors.black45, blurRadius: 4),
                            ],
                          ),
                          child: const Icon(
                            Icons.warning,
                            color: Color(0xFF050505),
                            size: 20,
                          ),
                        ),
                      ),
                      // Priority Rank Badge Circle (#1, #2, #3...)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 22,
                            minHeight: 22,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Theme.of(context).colorScheme.outline,
                              width: 1.5,
                            ),
                            boxShadow: const [
                              BoxShadow(color: Colors.black38, blurRadius: 2),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              '#${i + 1}',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (_myPosition != null)
              Marker(
                point: _myPosition!,
                width: 22,
                height: 22,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppBrandColors.blue,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: const [
                      BoxShadow(color: Colors.black38, blurRadius: 4),
                    ],
                  ),
                ),
              ),
          ];

          final mapCenter =
              _myPosition ??
              (hazards.isNotEmpty
                  ? LatLng(hazards.first.latitude!, hazards.first.longitude!)
                  : const LatLng(0, 0));
          final hasKnownCenter = _myPosition != null || hazards.isNotEmpty;

          return SafeArea(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: mapCenter,
                    initialZoom: hasKnownCenter ? 16.2 : 2.5,
                    minZoom: 2,
                    maxZoom: 19.5,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.main_app_spm',
                    ),
                    MarkerLayer(markers: markers),
                  ],
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  right: 12,
                  child: _HeaderBanner(hazardCount: hazards.length),
                ),
                Positioned(
                  right: 14,
                  bottom: 88,
                  child: _MapControls(
                    onRecenter: () {
                      final target =
                          _myPosition ??
                          (hazards.isNotEmpty
                              ? LatLng(
                                  hazards.first.latitude!,
                                  hazards.first.longitude!,
                                )
                              : null);
                      if (target == null) {
                        _startLocationTracking();
                        return;
                      }
                      _mapController.move(target, 16.2);
                    },
                  ),
                ),
                const Positioned(
                  left: 12,
                  right: 12,
                  bottom: 14,
                  child: _Legend(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showHazardDetailSheet(BuildContext context, Hazard hazard, int rank) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: context.appBorder),
      ),
      builder: (context) =>
          _HazardDetailBottomSheet(hazard: hazard, rank: rank),
    );
  }
}

class _HazardDetailBottomSheet extends StatefulWidget {
  final Hazard hazard;
  final int rank;

  const _HazardDetailBottomSheet({required this.hazard, required this.rank});

  @override
  State<_HazardDetailBottomSheet> createState() =>
      _HazardDetailBottomSheetState();
}

class _HazardDetailBottomSheetState extends State<_HazardDetailBottomSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Color _severityColor(String severity) {
    return SeverityColors.forSeverity(severity);
  }

  String _timeAgo(int? timestampMs) {
    if (timestampMs == null || timestampMs <= 0) return '-';
    final diff = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(timestampMs),
    );
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat(
      'd MMM',
    ).format(DateTime.fromMillisecondsSinceEpoch(timestampMs));
  }

  @override
  Widget build(BuildContext context) {
    final hazard = widget.hazard;
    final color = _severityColor(hazard.severity);
    final formattedDate = hazard.timestamp != null && hazard.timestamp! > 0
        ? DateFormat(
            'yyyy-MM-dd HH:mm',
          ).format(DateTime.fromMillisecondsSinceEpoch(hazard.timestamp!))
        : '-';

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: color,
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
                                '${hazard.locationName} • ${_timeAgo(hazard.timestamp)}',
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
                labelColor: context.appPrimaryAccent,
                unselectedLabelColor: Theme.of(
                  context,
                ).colorScheme.onSurfaceVariant,
                indicatorColor: context.appPrimaryAccent,
                tabs: [
                  const Tab(text: 'Details'),
                  Tab(text: 'Evidence (${hazard.media.length})'),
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
                        if (hazard.description.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: color.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              hazard.description,
                              style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                          ),
                        const SizedBox(height: 16),
                        _InfoCard(
                          icon: Icons.track_changes,
                          iconColor: SeverityColors.critical,
                          title: 'How sure are we?',
                          value: hazard.priorityScore == null
                              ? '-'
                              : '${hazard.priorityScore}% confident',
                        ),
                        const SizedBox(height: 10),
                        _InfoCard(
                          icon: Icons.straighten,
                          iconColor: SeverityColors.minor,
                          title: 'Size of damage',
                          value:
                              '${hazard.widthCm?.toStringAsFixed(0) ?? '-'} cm wide • ${hazard.depthCm?.toStringAsFixed(0) ?? '-'} cm deep',
                        ),
                        const SizedBox(height: 10),
                        _InfoCard(
                          icon: Icons.access_time,
                          iconColor: context.appSecondaryAccent,
                          title: 'Detected at',
                          value: formattedDate,
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: context.appBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Vibration',
                                style: TextStyle(
                                  color: context.appMutedText,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    hazard.vibrationG?.toStringAsFixed(2) ??
                                        '-',
                                    style: TextStyle(
                                      color: SeverityColors.textFor(
                                        'critical',
                                        Theme.of(context).brightness,
                                      ),
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'G',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    hazard.media.isEmpty
                        ? Center(
                            child: Text(
                              'No evidence photos attached',
                              style: TextStyle(color: context.appMutedText),
                            ),
                          )
                        : GridView.builder(
                            controller: scrollController,
                            padding: const EdgeInsets.all(20),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                ),
                            itemCount: hazard.media.length,
                            itemBuilder: (context, index) {
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  hazard.media[index].thumbnailUrl,
                                  fit: BoxFit.cover,
                                ),
                              );
                            },
                          ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;

  const _InfoCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.appSecondaryBorder),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: context.appMutedText, fontSize: 11),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderBanner extends StatelessWidget {
  final int hazardCount;

  const _HeaderBanner({required this.hazardCount});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xF20A1934)
            : _mapPanelLightBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hazard Map',
                  style: TextStyle(
                    color: isDark ? Colors.white : context.appText,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Live Database',
                  style: TextStyle(
                    color: isDark
                        ? const Color(0xFF00D29A)
                        : AppBrandColors.purple,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: SeverityColors.critical.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: SeverityColors.critical.withValues(alpha: 0.8),
              ),
            ),
            child: Text(
              '$hazardCount ${hazardCount == 1 ? 'Hazard' : 'Hazards'} Detected',
              style: TextStyle(
                color: SeverityColors.critical,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapControls extends StatelessWidget {
  const _MapControls({required this.onRecenter});

  final VoidCallback onRecenter;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return FloatingActionButton(
      heroTag: 'mapRecenter',
      onPressed: onRecenter,
      backgroundColor: isDark ? const Color(0xFF071A3D) : Colors.white,
      foregroundColor: AppBrandColors.blue,
      elevation: 5,
      shape: const CircleBorder(),
      child: const Icon(Icons.my_location),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget dot(Color color, String label) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: isDark ? Colors.white : context.appText,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xF20A1934)
            : _mapPanelLightBackground,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          dot(AppBrandColors.blue, 'My Device'),
          dot(SeverityColors.critical, 'Critical'),
          dot(SeverityColors.moderate, 'Moderate'),
          dot(SeverityColors.minor, 'Minor'),
        ],
      ),
    );
  }
}
