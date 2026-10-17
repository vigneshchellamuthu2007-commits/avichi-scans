import 'package:flutter/material.dart';
import 'package:smart_scan_app/core/theme/app_theme.dart';

class CustomButton extends StatelessWidget {
  final String text;
  final IconData icon;
  final VoidCallback onPressed;
  final bool isLoading;
  final Color? color;

  const CustomButton({
    Key? key,
    required this.text,
    required this.icon,
    required this.onPressed,
    this.isLoading = false,
    this.color,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: color ?? AppTheme.primaryColor,
        minimumSize: const Size(double.infinity, 56),
      ),
      onPressed: isLoading ? null : onPressed,
      icon: isLoading 
        ? const SizedBox(
            width: 24, 
            height: 24, 
            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
          ) 
        : Icon(icon, size: 24),
      label: Text(text),
    );
  }
}
