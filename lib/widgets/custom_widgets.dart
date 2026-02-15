import 'package:flutter/material.dart';

// Copy your _buildLargeIconButton logic here as a reusable Widget
class LargeIconButton extends StatelessWidget {
  final String text;
  final Color color;
  final VoidCallback onTap;
  final bool compact;

  const LargeIconButton({
    super.key, 
    required this.text, 
    required this.color, 
    required this.onTap, 
    this.compact = false
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: compact ? 12 : 25),
        decoration: BoxDecoration(
          color: color, 
          borderRadius: BorderRadius.circular(15), 
          border: Border.all(color: Colors.black45)
        ),
        child: Column(
          children: [
            Text(text, style: const TextStyle(fontSize: 18)),
            const Icon(Icons.add_circle_outline, size: 35),
          ],
        ),
      ),
    );
  }
}

// You can do the same for _buildInfoCard and _buildGoalCard