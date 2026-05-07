import 'package:flutter/material.dart';
import '../screens/login_screen.dart';
import '../services/auth_service.dart';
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
  bool isLoadingPasses = false;
  bool isLoadingBusNumbers = false;
  bool isLoadingStops = false;
  bool isCheckingSession = true;
  bool showPassDropdown = false;
  bool showBusRouteSection = false;
  bool showStopSection = false;
  String? _hiddenUserId;
  Map<String, dynamic>? userDetails;
  String? errorMessage;
  List<PassOption> passOptions = [];
  PassOption? selectedPassOption;
  List<String> busNumbers = [];
  String? selectedBusNumber;
  List<String> stops = [];
  String? selectedFromStop;
  String? selectedToStop;
  String? routeError;
  String? stopSelectionError;

  @override
  void initState() {
    super.initState();
    _validateSession();
  }

  Future<void> _validateSession() async {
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
      isCheckingSession = false;
    });
  }

  Future<void> _fetchPassOptions() async {
    if (isLoadingPasses) return;

    setState(() {
      isLoadingPasses = true;
      errorMessage = null;
    });

    try {
      final options = await UserService.instance.getPassOptions();
      setState(() {
        passOptions = options;
        if (selectedPassOption == null && passOptions.isNotEmpty) {
          selectedPassOption = passOptions.first;
        }
        showBusRouteSection = _isPointToPointPass();
      });
      if (showBusRouteSection) {
        await _loadBusNumbers();
      }
    } catch (error) {
      setState(() {
        errorMessage = error.toString();
      });
    } finally {
      setState(() {
        isLoadingPasses = false;
      });
    }
  }

  bool _isPointToPointPass() {
    final passType = selectedPassOption?.passType;
    return passType == 'College Student Concession Pass' ||
        passType == 'Point-to-Point Monthly Pass' ||
        passType == 'Free Student Pass';
  }

  Future<void> _loadBusNumbers() async {
    if (isLoadingBusNumbers || busNumbers.isNotEmpty) return;

    setState(() {
      isLoadingBusNumbers = true;
      routeError = null;
    });
    try {
      final numbers = await UserService.instance.getBusNumbers();
      setState(() {
        busNumbers = numbers;
      });
    } catch (error) {
      setState(() {
        routeError = error.toString();
      });
    } finally {
      setState(() {
        isLoadingBusNumbers = false;
      });
    }
  }

  Future<void> _loadStopsForBus() async {
    if (selectedBusNumber == null || selectedBusNumber!.isEmpty) {
      setState(() {
        routeError = 'Select a bus route first.';
      });
      return;
    }

    setState(() {
      isLoadingStops = true;
      stopSelectionError = null;
      stops = [];
      selectedFromStop = null;
      selectedToStop = null;
    });

    try {
      final result = await UserService.instance.getStopsForBus(selectedBusNumber!);
      setState(() {
        stops = result;
        showStopSection = stops.isNotEmpty;
      });
    } catch (error) {
      setState(() {
        stopSelectionError = error.toString();
      });
    } finally {
      setState(() {
        isLoadingStops = false;
      });
    }
  }

  Future<void> _tapFromStop() async {
    if (stops.isEmpty && selectedBusNumber != null) {
      await _loadStopsForBus();
    }
  }

  void _tapToStop() {
    if (selectedFromStop == null) {
      setState(() {
        stopSelectionError = 'Select From Stop first.';
      });
    }
  }

  void _resetIssueForm() {
    userIdController.clear();
    _hiddenUserId = null;
    userDetails = null;
    errorMessage = null;
    showPassDropdown = false;
    showBusRouteSection = false;
    showStopSection = false;
    busNumbers = [];
    selectedBusNumber = null;
    stops = [];
    selectedFromStop = null;
    selectedToStop = null;
    routeError = null;
    stopSelectionError = null;
    passOptions = [];
    selectedPassOption = null;
  }

  String? _extractUserRecordId(Map<String, dynamic> details) {
    if (details['id'] != null) return details['id'].toString();
    if (details['_id'] != null) return details['_id'].toString();
    return null;
  }

  Future<void> _checkUser() async {
    if (!_formKey.currentState!.validate()) return;

    final userId = userIdController.text.trim();
    setState(() {
      isLoading = true;
      _hiddenUserId = userId;
      userDetails = null;
      errorMessage = null;
      showPassDropdown = false;
      showBusRouteSection = false;
      showStopSection = false;
      busNumbers = [];
      selectedBusNumber = null;
      stops = [];
      selectedFromStop = null;
      selectedToStop = null;
      routeError = null;
      stopSelectionError = null;
      passOptions = [];
      selectedPassOption = null;
    });

    try {
      final details = await UserService.instance.getUserById(userId);
      setState(() {
        userDetails = details;
        _hiddenUserId = _extractUserRecordId(details) ?? userId;
      });
      await _fetchPassOptions();
      setState(() {
        showPassDropdown = passOptions.isNotEmpty;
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

  Future<void> _issuePass() async {
    if (selectedPassOption == null || _hiddenUserId == null) {
      setState(() {
        errorMessage = 'Select a valid pass and user before issuing.';
      });
      return;
    }

    if (_isPointToPointPass()) {
      if (selectedBusNumber == null || selectedBusNumber!.isEmpty) {
        setState(() {
          errorMessage = 'Please select and confirm a bus route.';
        });
        return;
      }
      if (selectedFromStop == null || selectedToStop == null) {
        setState(() {
          errorMessage = 'Please select both from and to stops.';
        });
        return;
      }
      if (selectedFromStop == selectedToStop) {
        setState(() {
          errorMessage = 'From and To stops cannot be the same.';
        });
        return;
      }
    }

    final userIdValue = int.tryParse(_hiddenUserId!) ?? _hiddenUserId!;

    final passPayload = <String, dynamic>{
      'passId': selectedPassOption!.id.isNotEmpty ? selectedPassOption!.id : 'P001',
      'userId': userIdValue,
      'passTypeName': selectedPassOption!.passType,
      if (_isPointToPointPass()) 'fromLocation': selectedFromStop,
      if (_isPointToPointPass()) 'toLocation': selectedToStop,
    };

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      await UserService.instance.createPass(passPayload);
      if (!mounted) return;
      final action = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return AlertDialog(
            title: const Text('Pass Issued'),
            content: const Text('The pass was created successfully. What would you like to do next?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop('new'),
                child: const Text('Issue New Pass'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop('exit'),
                child: const Text('Exit'),
              ),
            ],
          );
        },
      );

      if (action == 'new') {
        setState(() {
          _resetIssueForm();
        });
      } else if (action == 'exit') {
        if (mounted) {
          Navigator.of(context).pop();
        }
      }
    } catch (error) {
      setState(() {
        errorMessage = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    userIdController.dispose();
    super.dispose();
  }

  Widget _buildDetailsSection() {
    if (userDetails == null) return const SizedBox.shrink();

    final filteredEntries = userDetails!.entries.where((entry) {
      final lowerKey = entry.key.toLowerCase();
      if (lowerKey == 'userid' || lowerKey == 'id') {
        _hiddenUserId ??= entry.value?.toString();
        return false;
      }
      return true;
    }).toList();

    return SectionCard(
      title: 'User Details',
      subtitle: 'Data returned from /users/userid/{userId}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: filteredEntries.map((entry) {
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
                Expanded(flex: 5, child: Text(entry.value?.toString() ?? '-')),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isCheckingSession) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return PageContainer(
      title: 'Issue Pass',
      scrollable: true,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                SectionCard(
                  title: 'Lookup User',
                  subtitle: 'Enter a user ID and press Check.',
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: TextFormField(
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
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            height: 56,
                            child: ElevatedButton.icon(
                              onPressed: isLoading ? null : _checkUser,
                              icon: const Icon(Icons.search),
                              label: const Text('Check'),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (showPassDropdown) ...[
                        GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: _fetchPassOptions,
                          child: DropdownButtonFormField<PassOption>(
                            initialValue: selectedPassOption,
                            decoration: const InputDecoration(
                              labelText: 'Select Pass Type',
                              prefixIcon: Icon(Icons.confirmation_number_outlined),
                            ),
                            items: passOptions
                                .map(
                                  (option) => DropdownMenuItem<PassOption>(
                                    value: option,
                                    child: Text(option.passType),
                                  ),
                                )
                                .toList(),
                            onChanged: (option) async {
                              setState(() {
                                selectedPassOption = option;
                                showBusRouteSection = _isPointToPointPass();
                                if (!showBusRouteSection) {
                                  busNumbers = [];
                                  selectedBusNumber = null;
                                  showStopSection = false;
                                  stops = [];
                                  selectedFromStop = null;
                                  selectedToStop = null;
                                }
                              });
                              if (showBusRouteSection) {
                                await _loadBusNumbers();
                              }
                            },
                          ),
                        ),
                        const SizedBox(height: 16),
                      ] else if (isLoadingPasses) ...[
                        const SizedBox(height: 16),
                        const Center(child: CircularProgressIndicator()),
                      ] else ...[
                        const SizedBox(height: 16),
                        const Text('Pass types load after valid user check.'),
                      ],

                      if (showBusRouteSection) ...[
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: selectedBusNumber,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Select Bus Route',
                                  prefixIcon: Icon(Icons.directions_bus),
                                ),
                                items: busNumbers
                                    .map(
                                      (bus) => DropdownMenuItem<String>(
                                        value: bus,
                                        child: Text(bus),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (bus) {
                                  setState(() {
                                    selectedBusNumber = bus;
                                    stops = [];
                                    selectedFromStop = null;
                                    selectedToStop = null;
                                    showStopSection = false;
                                    stopSelectionError = null;
                                  });
                                },
                                hint: const Text('Select a bus route'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              height: 56,
                              child: ElevatedButton(
                                onPressed: selectedBusNumber == null ? null : _loadStopsForBus,
                                child: const Text('Confirm'),
                              ),
                            ),
                          ],
                        ),
                        if (routeError != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            routeError!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ],
                        const SizedBox(height: 16),
                      ],

                      if (showStopSection) ...[
                        GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: _tapFromStop,
                          child: DropdownButtonFormField<String>(
                            initialValue: selectedFromStop,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'From Stop',
                              prefixIcon: Icon(Icons.trip_origin),
                            ),
                            items: stops
                                .map(
                                  (stop) => DropdownMenuItem<String>(
                                    value: stop,
                                    child: Text(stop),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              setState(() {
                                selectedFromStop = value;
                                if (selectedToStop != null && selectedToStop == value) {
                                  selectedToStop = null;
                                }
                              });
                            },
                            hint: const Text('Select start stop'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: _tapToStop,
                          child: DropdownButtonFormField<String>(
                            initialValue: selectedToStop,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'To Stop',
                              prefixIcon: Icon(Icons.place),
                            ),
                            items: stops
                                .where((stop) => stop != selectedFromStop)
                                .map(
                                  (stop) => DropdownMenuItem<String>(
                                    value: stop,
                                    child: Text(stop),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              setState(() {
                                selectedToStop = value;
                              });
                            },
                            hint: const Text('Select end stop'),
                          ),
                        ),
                        if (stopSelectionError != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            stopSelectionError!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ],
                        const SizedBox(height: 16),
                      ],

                      if (showPassDropdown) ...[
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: (!isLoading &&
                                        (!_isPointToPointPass() ||
                                            (selectedFromStop != null && selectedToStop != null)))
                                ? _issuePass
                                : null,
                            icon: const Icon(Icons.send),
                            label: const Text('Issue Pass'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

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
        ),
      ),
    );
  }
  }

