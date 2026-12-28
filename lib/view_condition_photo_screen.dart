import 'dart:io';

import 'package:material_ui/material_ui.dart';

class ViewConditionPhotoScreen extends StatelessWidget {
  final String itemId;
  final String itemName;
  final String borrowerName;
  final File photo;

  const ViewConditionPhotoScreen({
    super.key,
    required this.itemId,
    required this.itemName,
    required this.borrowerName,
    required this.photo,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("View Condition")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              title: Text(itemName),
              subtitle: Text("ID: $itemId\nBorrower: $borrowerName"),
              isThreeLine: true,
            ),
          ),
          const SizedBox(height: 16),

          Image.file(
            photo,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Text("Unable to display image.");
            },
          ),
        ],
      ),
    );
  }
}
