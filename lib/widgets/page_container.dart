import 'package:flutter/material.dart';

class PageContainer extends StatelessWidget {
  const PageContainer({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.floatingActionButton,
    this.scrollable = false,
  });

  final String title;
  final Widget child;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final bodyChild = Padding(
      padding: const EdgeInsets.all(16),
      child: child,
    );

    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      floatingActionButton: floatingActionButton,
      body: SafeArea(
        child: scrollable ? SingleChildScrollView(child: bodyChild) : bodyChild,
      ),
    );
  }
}
