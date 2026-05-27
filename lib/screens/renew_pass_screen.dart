import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/user_service.dart';
import '../widgets/page_container.dart';
import '../widgets/section_card.dart';

class RenewPassScreen extends StatefulWidget {
  const RenewPassScreen({Key? key}) : super(key: key);

  @override
  State<RenewPassScreen> createState() => _RenewPassScreenState();
}

class _RenewPassScreenState extends State<RenewPassScreen> {
  final TextEditingController userIdController = TextEditingController();
  final DateFormat _displayDate = DateFormat('dd MMM yyyy');

  Map<String, dynamic>? userData;
  List<PassDetails> passes = [];
  Set<String> expandedPassIds = {};
  bool isLoading = false;
  bool isRenewing = false;

  @override
  void dispose() {
    userIdController.dispose();
    super.dispose();
  }

  Future<void> fetchPassDetails() async {
    final userId = userIdController.text.trim();
    if (userId.isEmpty) {
      showMessage('Please enter a User ID.');
      return;
    }

    setState(() {
      isLoading = true;
      userData = null;
      passes = [];
      expandedPassIds.clear();
    });

    try {
      final user = await UserService.instance.getUserById(userId);
      final userPasses = await UserService.instance.getPassesForUser(userId);

      setState(() {
        userData = user;
        passes = userPasses;
      });
    } catch (e) {
      print('Error fetching user passes: $e');
      showMessage('Failed to fetch passes. ${e.toString()}');
    } finally {
      setState(() => isLoading = false);
    }
  }

  bool _isExpired(DateTime expiryDate) {
    return expiryDate.isBefore(DateTime.now());
  }

  bool _isNearExpiry(DateTime expiryDate) {
    final now = DateTime.now();
    return expiryDate.isAfter(now) && expiryDate.difference(now).inDays <= 15;
  }

  bool _canRenewPass(String expiry) {
    final expiryDate = DateTime.tryParse(expiry);
    return expiryDate != null && (_isExpired(expiryDate) || _isNearExpiry(expiryDate));
  }

  Future<void> _renewPass(String passId) async {
    setState(() {
      isRenewing = true;
    });

    try {
      await UserService.instance.renewPass(passId);
      if (!mounted) return;
      await fetchPassDetails();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pass renewed successfully.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to renew pass: ${error.toString()}')),
      );
    } finally {
      if (!mounted) return;
      setState(() {
        isRenewing = false;
      });
    }
  }

  Widget buildInfoField(String label, String? value) {
    if (value == null || value.isEmpty) return const SizedBox.shrink();
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(
            _fieldIcons[label] ?? Icons.info_outline_rounded,
            size: 18,
            color: colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  void showMessage(String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  static const Map<String, IconData> _fieldIcons = {
    'Name': Icons.person_outline_rounded,
    'User ID': Icons.badge_outlined,
    'Mobile': Icons.phone_outlined,
    'Pass Type': Icons.confirmation_number_outlined,
    'From Location': Icons.trip_origin_rounded,
    'To Location': Icons.place_outlined,
    'Created At': Icons.schedule,
    'Expiry': Icons.event_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return PageContainer(
      title: 'Renew Pass',
      scrollable: true,
      child: Column(
        children: [
          SectionCard(
            title: 'Find Passes by User ID',
            subtitle: 'Enter a user ID to load all passes for that user.',
            child: Column(
              children: [
                TextField(
                  controller: userIdController,
                  decoration: const InputDecoration(
                    labelText: 'User ID',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: isLoading ? null : fetchPassDetails,
                    icon: const Icon(Icons.search_rounded),
                    label: const Text('Search'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (isLoading)
            const Center(child: CircularProgressIndicator())
          else if (userData != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.person_search_outlined,
                            color: colorScheme.primary,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                userData!['name']?.toString() ??
                                    'User information',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'User ID: ${userData!['userId']?.toString() ?? ''}',
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 16),
                    buildInfoField('Name', userData!['name']?.toString()),
                    buildInfoField('User ID', userData!['userId']?.toString()),
                    buildInfoField('Mobile', userData!['mobile']?.toString()),
                    const SizedBox(height: 8),
                    Text(
                      passes.isEmpty
                          ? 'No passes found for this user.'
                          : 'Passes found: ${passes.length}',
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          if (passes.isNotEmpty) ...[
            const SizedBox(height: 16),
            Column(
              children: passes.map((pass) {
                final expiryDate = DateTime.tryParse(pass.expiry);
                final isExpired = expiryDate != null && _isExpired(expiryDate);
                final isNearExpiry =
                    expiryDate != null && _isNearExpiry(expiryDate);
                final isExpanded = expandedPassIds.contains(pass.passId);

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    pass.passType.isNotEmpty
                                        ? pass.passType
                                        : pass.passId,
                                    style: textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'ID: ${pass.passId}',
                                    style: textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            if (isExpired || isNearExpiry)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: isExpired
                                      ? const Color(0xFFFEE2E2)
                                      : const Color(0xFFFFF7DE),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  isExpired ? 'Expired' : 'Near expiry',
                                  style: textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: isExpired
                                        ? const Color(0xFFB91C1C)
                                        : const Color(0xFF92400E),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (expiryDate != null)
                          Text(
                            'Expiry: ${_displayDate.format(expiryDate)}',
                            style: textTheme.bodyMedium,
                          ),
                        if (isExpanded) ...[
                          const SizedBox(height: 16),
                          const Divider(height: 1),
                          const SizedBox(height: 16),
                          buildInfoField('Pass Type', pass.passType),
                          buildInfoField('From Location', pass.fromLocation),
                          buildInfoField('To Location', pass.toLocation),
                          buildInfoField('Created At', pass.createdAt),
                          buildInfoField('Expiry', pass.expiry),
                          if (expiryDate != null && _canRenewPass(pass.expiry)) ...[
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(90, 36),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                ),
                                onPressed:
                                    isRenewing ? null : () => _renewPass(pass.passId),
                                child: isRenewing
                                    ? const SizedBox(
                                        height: 18,
                                        width: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text('Renew'),
                              ),
                            ),
                          ],
                        ],
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () {
                              setState(() {
                                if (isExpanded) {
                                  expandedPassIds.remove(pass.passId);
                                } else {
                                  expandedPassIds.add(pass.passId);
                                }
                              });
                            },
                            child: Text(isExpanded ? 'Close' : 'Show more'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
