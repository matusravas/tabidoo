import 'package:flutter/material.dart';

class CommonSearchBar extends StatelessWidget {
  final TextEditingController? controller;
  final String hintText;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  final bool readOnly;
  final VoidCallback? onClear;
  final bool alwaysShowClear;

  const CommonSearchBar({
    super.key,
    this.controller,
    this.hintText = 'What do you want to play?',
    this.onTap,
    this.onChanged,
    this.autofocus = false,
    this.readOnly = false,
    this.onClear,
    this.alwaysShowClear = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFF0A0A0A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: controller,
        onTap: onTap,
        onChanged: onChanged,
        autofocus: autofocus,
        readOnly: readOnly,
        style: const TextStyle(color: Colors.white, fontSize: 16),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(
            color: Colors.grey[400],
            fontWeight: FontWeight.w500,
          ),
          prefixIcon: const Icon(Icons.search, color: Colors.white),
          suffixIcon: _shouldShowClear()
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.white),
                  onPressed: onClear ?? () {
                    if (controller != null) {
                      controller!.clear();
                      onChanged?.call('');
                    } else {
                      Navigator.maybePop(context);
                    }
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 16,
            horizontal: 20,
          ),
        ),
      ),
    );
  }

  bool _shouldShowClear() {
    if (alwaysShowClear) return true;
    if (controller != null && controller!.text.isNotEmpty) return true;
    return false;
  }
}
