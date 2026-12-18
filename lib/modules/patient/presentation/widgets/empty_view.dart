import 'package:flutter/material.dart';

class EmptyView extends StatelessWidget {
  const EmptyView();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        SizedBox(height: 24),
        SizedBox(height: 16),
        Spacer(),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'No cases yet.\nTap “New Case” to start your first analysis.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.white70),
          ),
        ),
        Spacer(),
      ],
    );
  }
}
