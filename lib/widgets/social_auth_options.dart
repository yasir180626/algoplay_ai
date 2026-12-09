import 'package:flutter/material.dart';

class SocialAuthOptions extends StatelessWidget {
  const SocialAuthOptions({required this.onProviderSelected, super.key});

  final ValueChanged<String> onProviderSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 520) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Divider(color: Colors.white.withValues(alpha: 0.3))),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text('ATAU LANJUTKAN DENGAN',
                      style: TextStyle(color: Colors.white70, fontSize: 10)),
                  ),
                  Expanded(child: Divider(color: Colors.white.withValues(alpha: 0.3))),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _ProviderButton(label: 'Google', icon: Icons.g_mobiledata,
                    compact: true, onPressed: () => onProviderSelected('Google / Gmail'))),
                  const SizedBox(width: 8),
                  Expanded(child: _ProviderButton(label: 'Facebook', icon: Icons.facebook,
                    compact: true, onPressed: () => onProviderSelected('Facebook'))),
                  const SizedBox(width: 8),
                  Expanded(child: _ProviderButton(label: 'Apple', icon: Icons.apple,
                    compact: true, onPressed: () => onProviderSelected('Apple'))),
                ],
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Divider(color: Colors.white.withValues(alpha: 0.3))),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text('ATAU LANJUTKAN DENGAN',
                    style: TextStyle(color: Colors.white70, fontSize: 11)),
                ),
                Expanded(child: Divider(color: Colors.white.withValues(alpha: 0.3))),
              ],
            ),
            const SizedBox(height: 12),
            _ProviderButton(label: 'Google / Gmail', icon: Icons.g_mobiledata,
              onPressed: () => onProviderSelected('Google / Gmail')),
            const SizedBox(height: 8),
            _ProviderButton(label: 'Facebook', icon: Icons.facebook,
              onPressed: () => onProviderSelected('Facebook')),
            const SizedBox(height: 8),
            _ProviderButton(label: 'Apple', icon: Icons.apple,
              onPressed: () => onProviderSelected('Apple')),
          ],
        );
      },
    );
  }
}

class _ProviderButton extends StatelessWidget {
  const _ProviderButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.compact = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: compact ? 20 : 22),
          SizedBox(width: compact ? 3 : 8),
          Flexible(
            child: Text(
              compact ? label : 'Lanjutkan dengan $label',
              maxLines: compact ? 1 : 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: compact ? 10 : 14),
            ),
          ),
        ],
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        minimumSize: Size.fromHeight(compact ? 42 : 44),
        padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 12),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
