import 'package:flutter/material.dart';

class MetricCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String unit;
  final String status;
  final VoidCallback? onTap;
  final Color iconBg;
  final Color iconColor;

  const MetricCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.unit,
    required this.status,
    this.onTap,
    this.iconBg = const Color(0xFFE8F1EF),
    this.iconColor = const Color(0xFF2F8D7C),
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8E5E1)),
          ),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                    child: Icon(icon, size: 18, color: iconColor),
                  ),
                  const Spacer(),
                  Text(status, style: const TextStyle(fontSize: 13, color: Color(0xFF6D7A77))),
                ],
              ),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: value,
                        style: const TextStyle(
                          color: Color(0xFF132625),
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          height: 0.95,
                        ),
                      ),
                      if (unit.isNotEmpty)
                        TextSpan(
                          text: ' $unit',
                          style: const TextStyle(color: Color(0xFF61706D), fontSize: 16, fontWeight: FontWeight.w500),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(title, style: const TextStyle(fontSize: 15, color: Color(0xFF546562))),
            ],
          ),
        ),
      ),
    );
  }
}