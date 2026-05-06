import 'package:flutter/material.dart';
import '../services/user_service.dart';
import '../widgets/page_container.dart';
import '../widgets/section_card.dart';

class IssuePassScreen extends StatefulWidget {
  const IssuePassScreen({Key? key}) : super(key: key);

  @override
  State<IssuePassScreen> createState() => _IssuePassScreenState();
}

class _IssuePassScreenState extends State<IssuePassScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController userIdController = TextEditingController();
  bool isLoading = false;
  Map<String, dynamic>? userDetails;
  String? errorMessage;

  Future<void> _checkUser() async {
    if (!_formKey.currentState!.validate()) return;

    final userId = userIdController.text.trim();
    setState(() {
      isLoading = true;
      userDetails = null;
      errorMessage = null;
    });

    try {
      final details = await UserService.instance.getUserById(userId);
      setState(() {
        userDetails = details;
      });
    } catch (error) {
      setState(() {
        errorMessage = error.toString();
      });
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    userIdController.dispose();
    super.dispose();
  }

  Widget _buildDetailsSection() {
    if (userDetails == null) return const SizedBox.shrink();

    return SectionCard(
      title: 'User Details',
      subtitle: 'Data returned from /userid/{userId}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: userDetails!.entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    entry.key,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: Text(entry.value?.toString() ?? '-'),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageContainer(
      title: 'Issue Pass',
      scrollable: true,
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            SectionCard(
              title: 'Lookup User',
              subtitle: 'Enter a user ID and press Check.',
              child: Column(
                children: [
                  TextFormField(
                    controller: userIdController,
                    decoration: const InputDecoration(
                      labelText: 'User ID',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a User ID';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: isLoading ? null : _checkUser,
                      icon: const Icon(Icons.search),
                      label: const Text('Check'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  if (isLoading) ...[
                    const SizedBox(height: 16),
                    const Center(child: CircularProgressIndicator()),
                  ],
                  if (errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      errorMessage!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildDetailsSection(),
          ],
        ),
      ),
    );
  }
}
