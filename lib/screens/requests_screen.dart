import 'package:flutter/material.dart';

import '../screens/login_screen.dart';
import '../services/auth_service.dart';
import '../services/renew_request_service.dart';
import '../widgets/page_container.dart';
import '../widgets/state_views.dart';

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  static const int _defaultPageSize = 10;
  static const List<String> _statusOptions = [
    'WAITING',
    'APPROVED',
    'REJECTED',
  ];

  bool _isCheckingSession = true;
  bool _isLoading = false;
  bool _isActionInProgress = false;
  String? _errorMessage;
  String _statusFilter = 'WAITING';
  int _currentPage = 1;
  int _totalPages = 1;
  int _pageSize = _defaultPageSize;
  int _totalItems = 0;
  List<RenewRequestSummary> _requests = [];

  @override
  void initState() {
    super.initState();
    _validateSessionAndLoad();
  }

  Future<void> _validateSessionAndLoad() async {
    final isValid = await AuthService.instance.validateSession();
    if (!mounted) return;
    if (!isValid) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
      return;
    }

    setState(() {
      _isCheckingSession = false;
    });

    await _loadRequests();
  }

  Future<void> _loadRequests() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await RenewRequestService.instance.getRenewRequests(
        status: _statusFilter != 'WAITING' ? _statusFilter : null,
        page: _currentPage,
        limit: _pageSize,
      );

      _requests = response.renewRequests;
      _currentPage = response.currentPage;
      _totalPages = response.numberOfPages;
      _pageSize = response.pageSize;
      _totalItems = response.totalItems;
    } catch (error) {
      _errorMessage = 'Unable to load renewal requests.';
      debugPrint('Renew request load error: $error');
    } finally {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _changeStatusFilter(String? status) async {
    if (status == null || status == _statusFilter) {
      return;
    }

    setState(() {
      _statusFilter = status;
      _currentPage = 1;
    });

    await _loadRequests();
  }

  Future<void> _goToPreviousPage() async {
    if (_currentPage <= 1) {
      return;
    }

    setState(() {
      _currentPage -= 1;
    });

    await _loadRequests();
  }

  Future<void> _goToNextPage() async {
    if (_currentPage >= _totalPages) {
      return;
    }

    setState(() {
      _currentPage += 1;
    });

    await _loadRequests();
  }

  Future<void> _handleRequestAction(String requestId, bool approve) async {
    setState(() {
      _isActionInProgress = true;
    });

    try {
      if (approve) {
        await RenewRequestService.instance.approveRenewRequest(requestId);
      } else {
        await RenewRequestService.instance.rejectRenewRequest(requestId);
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      await _loadRequests();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve
                ? 'Request approved successfully.'
                : 'Request rejected successfully.',
          ),
        ),
      );
    } catch (error) {
      debugPrint('Request action error: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve
                ? 'Failed to approve request.'
                : 'Failed to reject request.',
          ),
        ),
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _isActionInProgress = false;
      });
    }
  }

  Future<void> _openRequestDetails(String requestId) async {
    await showDialog<void>(
      context: context,
      builder: (context) {
        return FutureBuilder<RenewRequestDetail>(
          future: RenewRequestService.instance.getRenewRequestDetail(requestId),
          builder: (context, snapshot) {
            return AlertDialog(
              title: const Text('Request Details'),
              content: snapshot.connectionState != ConnectionState.done
                  ? const SizedBox(
                      height: 120,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : snapshot.hasError
                      ? Text('Unable to load details: ${snapshot.error}')
                      : SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _DetailItem(
                                label: 'Request ID',
                                value: snapshot.data!.id,
                              ),
                              _DetailItem(
                                label: 'Pass Type',
                                value: snapshot.data!.passTypeName,
                              ),
                              _DetailItem(
                                label: 'Status',
                                value: snapshot.data!.status,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Pass Data',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 6),
                              _DetailItem(
                                label: 'Pass ID',
                                value: snapshot.data!.pass.passId,
                              ),
                              _DetailItem(
                                label: 'From',
                                value: snapshot.data!.pass.fromLocation,
                              ),
                              _DetailItem(
                                label: 'To',
                                value: snapshot.data!.pass.toLocation,
                              ),
                              _DetailItem(
                                label: 'Created At',
                                value: snapshot.data!.pass.createdAt,
                              ),
                              _DetailItem(
                                label: 'Expiry',
                                value: snapshot.data!.pass.expiry,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'User Data',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 6),
                              _DetailItem(
                                label: 'User ID',
                                value: snapshot.data!.user.userId,
                              ),
                              _DetailItem(
                                label: 'Name',
                                value: snapshot.data!.user.name,
                              ),
                              _DetailItem(
                                label: 'Mobile',
                                value: snapshot.data!.user.mobile,
                              ),
                              if (snapshot.data!.user.email != null &&
                                  snapshot.data!.user.email!.isNotEmpty)
                                _DetailItem(
                                  label: 'Email',
                                  value: snapshot.data!.user.email!,
                                ),
                              _DetailItem(
                                label: 'DOB',
                                value: snapshot.data!.user.dob,
                              ),
                              _DetailItem(
                                label: 'Created At',
                                value: snapshot.data!.user.createdAt,
                              ),
                            ],
                          ),
                        ),
              actions: [
                if (snapshot.connectionState == ConnectionState.done &&
                    !snapshot.hasError &&
                    snapshot.data?.status == 'WAITING')
                  TextButton(
                    onPressed: _isActionInProgress
                        ? null
                        : () => _handleRequestAction(requestId, false),
                    child: const Text('Reject'),
                  ),
                TextButton(
                  onPressed: _isActionInProgress
                      ? null
                      : () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
                if (snapshot.connectionState == ConnectionState.done &&
                    !snapshot.hasError &&
                    snapshot.data?.status == 'WAITING')
                  ElevatedButton(
                    onPressed: _isActionInProgress
                        ? null
                        : () => _handleRequestAction(requestId, true),
                    child: const Text('Approve'),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingSession) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return PageContainer(
      title: 'Renewal Requests',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colorScheme.surfaceVariant.withOpacity(0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _statusFilter,
                        decoration: const InputDecoration(
                          labelText: 'Status',
                          border: OutlineInputBorder(),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                        items: _statusOptions
                            .map(
                              (status) => DropdownMenuItem<String>(
                                value: status,
                                child: Text(
                                  status == 'ALL' ? 'All statuses' : status,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: _changeStatusFilter,
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed:
                          _currentPage > 1 && !_isLoading ? _goToPreviousPage : null,
                      icon: const Icon(Icons.chevron_left),
                      label: const Text('Previous'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _currentPage < _totalPages && !_isLoading
                          ? _goToNextPage
                          : null,
                      icon: const Icon(Icons.chevron_right),
                      label: const Text('Next'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Page $_currentPage of $_totalPages · $_totalItems item${_totalItems == 1 ? '' : 's'}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _isLoading
                ? const LoadingView(message: 'Fetching latest renewal requests...')
                : _errorMessage != null
                    ? ErrorView(
                        title: _errorMessage!,
                        onRetry: _loadRequests,
                      )
                    : _requests.isEmpty
                        ? EmptyView(
                            title: 'No renewal requests',
                            subtitle: 'No matching requests were found.',
                            icon: Icons.mark_email_read_outlined,
                          )
                        : ListView.separated(
                            itemCount: _requests.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final request = _requests[index];
                              return Card(
                                child: InkWell(
                                  onTap: () => _openRequestDetails(request.id),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                color: const Color(
                                                  0xFFD97706,
                                                ).withOpacity(0.12),
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: const Icon(
                                                Icons.mark_email_unread_outlined,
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
                                                    request.passTypeName,
                                                    style: textTheme.titleMedium?.copyWith(
                                                      fontWeight: FontWeight.w700,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    'Request ID: ${request.id}',
                                                    style:
                                                        textTheme.bodySmall?.copyWith(
                                                      color: colorScheme.onSurfaceVariant,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFEEF2FF),
                                                borderRadius: BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                request.status,
                                                style: textTheme.labelSmall?.copyWith(
                                                  color: const Color(0xFF4338CA),
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        const Divider(height: 1),
                                        const SizedBox(height: 12),
                                        Wrap(
                                          spacing: 16,
                                          runSpacing: 6,
                                          children: [
                                            _InfoChip(
                                              icon: Icons.confirmation_number_outlined,
                                              label: request.passId,
                                            ),
                                            _InfoChip(
                                              icon: Icons.info_outline,
                                              label: request.status,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 14),
                                        Text(
                                          'Tap to view full request details',
                                          style: textTheme.bodySmall?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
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
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _DetailItem extends StatelessWidget {
  const _DetailItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Text(
              '$label:',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
