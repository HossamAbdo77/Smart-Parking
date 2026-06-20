import 'package:flutter/material.dart';

class StaticPage extends StatelessWidget {
  const StaticPage({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(subtitle, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ),
      ),
    );
  }
}
