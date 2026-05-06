import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../widgets/page_container.dart';
import '../widgets/state_views.dart';

class RequestsScreen extends StatelessWidget {
  const RequestsScreen({super.key});

  Future<void> _approveRequest(String userId, String passType) async {
    try {
      final now = DateTime.now();
      late DateTime validTill;

      // Calculate new validTill based on passType
      switch (passType) {
        case 'Monthly Season Ticket':
        case 'College Student Concession Pass':
        case 'Point-to-Point Monthly Pass':
          validTill = DateTime(now.year, now.month + 1, now.day);
          break;
        case 'Weekly Pass':
          validTill = now.add(const Duration(days: 7));
          break;
        case 'Senior Citizen Concession Pass':
        case 'Govt. Employee Travel Pass':
        case 'All India Service Pass':
        case 'Differently-Abled Pass':
        case 'Free Student Pass':
          validTill = DateTime(now.year + 1, now.month, now.day);
          break;
        default:
          validTill = now;
      }

      final String validTillStr = '${validTill.day.toString().padLeft(2, '0')}-'
          '${validTill.month.toString().padLeft(2, '0')}-${validTill.year}';

      final passRef = FirebaseFirestore.instance
          .collection('passes')
          .doc(passType)
          .collection(passType)
          .doc(userId);
      final requestRef = FirebaseFirestore.instance.collection('renew_request').doc(userId);

      // Update the validTill date
      await passRef.update({'validTill': validTillStr});

      // Delete the renewal request document
      await requestRef.delete();
    } catch (e) {
      print("Error approving request: $e");
    }
  }

  Future<void> _rejectRequest(String userId) async {
    try {
      await FirebaseFirestore.instance.collection('renew_request').doc(userId).delete();
    } catch (e) {
      print("Error rejecting request: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageContainer(
      title: 'Renewal Requests',
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('renew_request').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const ErrorView(title: 'Unable to load requests');
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView(message: 'Fetching latest renewal requests...');
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const EmptyView(
              title: 'No renewal requests',
              subtitle: 'New requests will appear here when commuters submit them.',
              icon: Icons.mark_email_read_outlined,
            );
          }

          final docs = snapshot.data!.docs;
          final colorScheme = Theme.of(context).colorScheme;
          final textTheme = Theme.of(context).textTheme;

          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final userId = doc.id;
              final data = doc.data() as Map<String, dynamic>;
              final passType = data['passType'] ?? 'Unknown';
              final name = data['name'] as String?;
              final mobile = data['mobile'] as String?;

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Header row ─────────────────────────────────
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD97706).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.person_outline_rounded,
                              color: Color(0xFFD97706),
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name != null && name.isNotEmpty ? name : userId,
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'ID: $userId',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: const Color(0xFFF59E0B), width: 0.8),
                            ),
                            child: Text(
                              'Pending',
                              style: textTheme.labelSmall?.copyWith(
                                color: const Color(0xFFB45309),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1),
                      const SizedBox(height: 12),

                      // ── Info row ───────────────────────────────────
                      Wrap(
                        spacing: 16,
                        runSpacing: 6,
                        children: [
                          _InfoChip(
                            icon: Icons.confirmation_number_outlined,
                            label: passType,
                          ),
                          if (mobile != null && mobile.isNotEmpty)
                            _InfoChip(
                              icon: Icons.phone_outlined,
                              label: mobile,
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // ── Action buttons ─────────────────────────────
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _rejectRequest(userId),
                              icon: const Icon(Icons.close_rounded, size: 18),
                              label: const Text('Reject'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: colorScheme.error,
                                side: BorderSide(
                                    color:
                                        colorScheme.error.withValues(alpha: 0.5)),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _approveRequest(userId, passType),
                              icon: const Icon(Icons.check_rounded, size: 18),
                              label: const Text('Approve'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF059669),
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}
