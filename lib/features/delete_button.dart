import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import '../../core/models/hazard.dart';
import '../../core/services/firebase_service.dart';
import '../core/theme/app_theme.dart';

class DeleteHazardButton extends StatefulWidget {
  final Hazard hazard;
  const DeleteHazardButton({super.key, required this.hazard});

  @override
  State<DeleteHazardButton> createState() => _DeleteHazardButtonState();
}

class _DeleteHazardButtonState extends State<DeleteHazardButton> {
  String _userRole = 'onsite_worker';
  bool _isRoleLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserRole();
  }

  Future<void> _loadUserRole() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final snapshot = await FirebaseDatabase.instance
            .ref('users/${user.uid}/role')
            .get();
        if (snapshot.exists && mounted) {
          setState(() {
            _userRole = (snapshot.value ?? 'onsite_worker')
                .toString()
                .toLowerCase();
            _isRoleLoading = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isRoleLoading = false;
        });
      }
    }
  }

  void _showDeleteHazardDialog(BuildContext context, Hazard hazard) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text('Delete False Anomaly'),
        content: Text(
          'Are you sure you want to permanently remove this ticket? This action cannot be undone.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: SeverityColors.critical,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () async {
              await DatabaseService.mapApiDb('hazards/${hazard.id}').remove();
              if (!context.mounted) return;
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close sheet
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'False anomaly deleted successfully.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onPrimary,
                    ),
                  ),
                  backgroundColor: SeverityColors.fixed,
                ),
              );
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isRoleLoading || _userRole != 'backdoor_admin') {
      return const SizedBox.shrink();
    }

    return IconButton(
      icon: const Icon(Icons.delete_outline, color: SeverityColors.critical),
      tooltip: 'Delete False Anomaly',
      onPressed: () => _showDeleteHazardButtonAction(context),
    );
  }

  void _showDeleteHazardButtonAction(BuildContext context) {
    _showDeleteHazardDialog(context, widget.hazard);
  }
}
