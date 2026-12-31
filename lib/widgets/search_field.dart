// SPDX-License-Identifier: AGPL-3.0-only

import 'package:material_ui/material_ui.dart';

class SearchField extends StatefulWidget {
  const SearchField({
    required this.onChanged,
    this.autofocus = true,
  });

  final void Function(String) onChanged;
  final bool autofocus;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  final controller = TextEditingController();

  @override
  Widget build(context) {
    return TextField(
      onChanged: (text) {
        text = text.trim().toLowerCase();
        widget.onChanged(text);
      },
      autofocus: widget.autofocus,
      controller: controller,
      decoration: InputDecoration(
        hintText: 'Search...',
        contentPadding: const .all(10),
        suffixIcon: IconButton(
          onPressed: () {
            controller.clear();
            widget.onChanged('');
          },
          icon: const Icon(Icons.clear),
        ),
      ),
    );
  }
}
