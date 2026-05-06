import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../widgets/page_container.dart';
import '../widgets/section_card.dart';

class RenewPassScreen extends StatefulWidget {
  const RenewPassScreen({Key? key}) : super(key: key);

  @override
  State<RenewPassScreen> createState() => _RenewPassScreenState();
}

class _RenewPassScreenState extends State<RenewPassScreen> {
  final TextEditingController userIdController = TextEditingController();

  List<String> passTypes = [];
  String? selectedPassType;

  Map<String, dynamic>? userData;
  DateTime? currentValidTill;

  bool allowRenewal = false;
  bool confirmRenew = false;

  @override
  void initState() {
    super.initState();
    fetchPassTypes();
  }

  Future<void> fetchPassTypes() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('passes').get();
      final ids = snapshot.docs.map((doc) => doc.id).toList();
      setState(() {
        passTypes = ids;
        if (passTypes.isNotEmpty) selectedPassType = passTypes.first;
      });
      print('Pass types fetched: $passTypes');
    } catch (e) {
      print('Failed to fetch pass types: $e');
      showMessage("Failed to fetch pass types.");
    }
  }

  Future<bool> isUserIdExistsInPassType(String userId, String passType) async {
    try {
      final docSnapshot = await FirebaseFirestore.instance
          .collection('passes')
          .doc(passType)
          .collection(passType)
          .doc(userId)
          .get();
      return docSnapshot.exists;
    } catch (e) {
      print('Error checking userId in passType: $e');
      return false;
    }
  }

  Future<void> fetchPassDetails() async {
    final userId = userIdController.text.trim();
    final passType = selectedPassType;

    if (userId.isEmpty) {
      showMessage("Please enter a User ID.");
      return;
    }
    if (passType == null) {
      showMessage("Please select a Pass Type.");
      return;
    }

    bool exists = await isUserIdExistsInPassType(userId, passType);
    if (!exists) {
      showMessage("User ID not found in selected Pass Type.");
      setState(() {
        userData = null;
        allowRenewal = false;
        confirmRenew = false;
      });
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('passes')
          .doc(passType)
          .collection(passType)
          .doc(userId)
          .get();

      if (!doc.exists) {
        showMessage("User data not found.");
        setState(() {
          userData = null;
          allowRenewal = false;
          confirmRenew = false;
        });
        return;
      }

      final data = doc.data()!;
      final now = DateTime.now();
      final validTillDate = DateFormat('dd-MM-yyyy').parse(data['validTill']);

      final daysDifference = validTillDate.difference(now).inDays;

      bool canRenew = false;
      if (now.isAfter(validTillDate) || now.isAtSameMomentAs(validTillDate)) {
        canRenew = true;
      } else if (daysDifference <= 15 && daysDifference >= 0) {
        canRenew = true;
      } else {
        canRenew = false;
        showMessage("Renewal only allowed within 15 days before expiry or after expiry.");
      }

      setState(() {
        userData = data;
        currentValidTill = validTillDate;
        allowRenewal = canRenew;
        confirmRenew = false;
      });
   } catch (e, stacktrace) {
  print('Error fetching pass details: $e');
  print(stacktrace);
  showMessage("Failed to fetch pass details: $e");
}

  }

  Future<void> renewPass() async {
    final userId = userIdController.text.trim();
    final passType = selectedPassType;

    if (userData == null) {
      showMessage("Please fetch user details first.");
      return;
    }
    if (!confirmRenew) {
      showMessage("Please confirm renewal.");
      return;
    }
    if (passType == null) {
      showMessage("Pass Type not selected.");
      return;
    }

    final now = DateTime.now();
    final currentExpiry = DateFormat('dd-MM-yyyy').parse(userData!['validTill']);
    final renewalStart = now.isAfter(currentExpiry) || now.isAtSameMomentAs(currentExpiry) ? now : currentExpiry;

    late DateTime validTill;

    switch (passType) {
      case 'Monthly Season Ticket':
      case 'College Student Concession Pass':
      case 'Point-to-Point Monthly Pass':
        validTill = DateTime(renewalStart.year, renewalStart.month + 1, renewalStart.day);
        break;
      case 'Weekly Pass':
        validTill = renewalStart.add(const Duration(days: 7));
        break;
      case 'Senior Citizen Concession Pass':
      case 'Govt. Employee Travel Pass':
      case 'All India Service Pass':
      case 'Differently-Abled Pass':
      case 'Free Student Pass':
        validTill = DateTime(renewalStart.year + 1, renewalStart.month, renewalStart.day);
        break;
      default:
        validTill = renewalStart;
    }

    try {
      await FirebaseFirestore.instance
          .collection('passes')
          .doc(passType)
          .collection(passType)
          .doc(userId)
          .update({'validTill': DateFormat('dd-MM-yyyy').format(validTill)});

      showMessage("Pass renewed successfully till ${DateFormat('dd-MM-yyyy').format(validTill)}!");

      setState(() {
        userData = null;
        allowRenewal = false;
        confirmRenew = false;
        userIdController.clear();
      });
    } catch (e) {
      print('Error renewing pass: $e');
      showMessage("Failed to renew pass.");
    }
  }

  void showMessage(String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
  }

  @override
  void dispose() {
    userIdController.dispose();
    super.dispose();
  }

  static const _fieldIcons = <String, IconData>{
    'Name': Icons.person_outline_rounded,
    'Current Valid Till': Icons.event_outlined,
    'From Stop': Icons.trip_origin_rounded,
    'To Stop': Icons.place_outlined,
    'Pass Type': Icons.confirmation_number_outlined,
    'Mobile': Icons.phone_outlined,
  };

  Widget buildPassDetailField(String label, String? value) {
    if (value == null || value.isEmpty) return const SizedBox.shrink();
    final colorScheme = Theme.of(context).colorScheme;
    final icon = _fieldIcons[label] ?? Icons.info_outline_rounded;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: colorScheme.primary),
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
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return PageContainer(
      title: 'Renew Pass',
      scrollable: true,
      child: Column(
        children: [
          // ── Search card ─────────────────────────────────────────────
          SectionCard(
            title: 'Find Existing Pass',
            subtitle: 'Select a pass category and search by user ID.',
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  value: selectedPassType,
                  decoration: const InputDecoration(
                    labelText: 'Select Pass Type',
                    prefixIcon: Icon(Icons.confirmation_number_outlined),
                  ),
                  items: passTypes
                      .map((pt) => DropdownMenuItem(value: pt, child: Text(pt)))
                      .toList(),
                  onChanged: (val) {
                    setState(() {
                      selectedPassType = val;
                      userData = null;
                      allowRenewal = false;
                      confirmRenew = false;
                      userIdController.clear();
                    });
                  },
                ),
                const SizedBox(height: 12),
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
                    onPressed: fetchPassDetails,
                    icon: const Icon(Icons.search_rounded),
                    label: const Text('Search'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Pass details card ────────────────────────────────────────
          if (userData != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Card header with status badge
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.credit_card_rounded,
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
                                'Pass Details',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                userData!['passType'] ?? '',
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
                            color: allowRenewal
                                ? const Color(0xFFD1FAE5)
                                : const Color(0xFFFEE2E2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: allowRenewal
                                  ? const Color(0xFF059669)
                                  : colorScheme.error,
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            allowRenewal ? 'Renewable' : 'Not Due',
                            style: textTheme.labelSmall?.copyWith(
                              color: allowRenewal
                                  ? const Color(0xFF065F46)
                                  : colorScheme.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 16),

                    // Details
                    buildPassDetailField('Name', userData!['name']),
                    buildPassDetailField('Current Valid Till', userData!['validTill']),
                    buildPassDetailField('From Stop', userData!['fromStop']),
                    buildPassDetailField('To Stop', userData!['toStop']),

                    const SizedBox(height: 8),
                    const Divider(height: 1),
                    const SizedBox(height: 4),

                    CheckboxListTile(
                      title: const Text('I confirm renewal for this user'),
                      value: confirmRenew,
                      onChanged: allowRenewal
                          ? (val) => setState(() => confirmRenew = val ?? false)
                          : null,
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: allowRenewal && confirmRenew ? renewPass : null,
                        icon: const Icon(Icons.autorenew_rounded),
                        label: const Text('Renew Pass'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: allowRenewal && confirmRenew
                              ? const Color(0xFF059669)
                              : null,
                          foregroundColor: allowRenewal && confirmRenew
                              ? Colors.white
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
