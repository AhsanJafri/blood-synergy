import 'package:blood_synergy_app/widgets/app_tab_header.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Explicit destinations avoid the backend links that previously led to
/// digital product checkout during App Store review.
class SupplementsScreen extends StatelessWidget {
  const SupplementsScreen({super.key});

  static final Uri educationUrl =
      Uri.parse('https://www.drtaylorseminars.com/');
  static final Uri supplementsUrl =
      Uri.parse('https://www.drtaylorseminars.com/supplements');

  Future<void> _openWebsite(BuildContext context, Uri url) async {
    try {
      final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (opened || !context.mounted) return;
    } catch (_) {
      if (!context.mounted) return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Could not open the website. Please try again.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F8),
      body: Column(
        children: [
          const AppTabHeader(
            title: 'Wellness',
            subtitle: 'Learn about lab patterns and explore wellness options.',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Explore wellness',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF202124),
                      ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Start with educational resources about blood lab patterns. '
                  'Free videos can be added to the website as they become available.',
                  style: TextStyle(fontSize: 15, height: 1.4),
                ),
                const SizedBox(height: 22),
                _WellnessLinkCard(
                  icon: Icons.menu_book_rounded,
                  title: 'Learn about blood labs',
                  description:
                      'Visit Dr Taylor Seminars for educational content.',
                  action: 'Open education website',
                  onTap: () => _openWebsite(context, educationUrl),
                ),
                const SizedBox(height: 14),
                _WellnessLinkCard(
                  icon: Icons.spa_rounded,
                  title: 'Explore supplement options',
                  description:
                      'Read the wellness patterns and find physical supplements on the website.',
                  action: 'Open wellness website',
                  onTap: () => _openWebsite(context, supplementsUrl),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Wellness information is educational and is not medical advice. '
                  'Talk with a licensed clinician before starting supplements.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF62656A)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WellnessLinkCard extends StatelessWidget {
  const _WellnessLinkCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.action,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE3E3E6)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: Theme.of(context).primaryColor, size: 28),
              const SizedBox(height: 12),
              Text(title,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(description,
                  style: const TextStyle(fontSize: 14, height: 1.35)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(action,
                      style: TextStyle(
                        color: Theme.of(context).primaryColor,
                        fontWeight: FontWeight.w700,
                      )),
                  const SizedBox(width: 5),
                  Icon(Icons.open_in_new,
                      color: Theme.of(context).primaryColor, size: 16),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Retained for recommendation cards that share the wellness color palette.
Color hexToRgba(String hex, double opacity) {
  final value = int.parse(hex.replaceAll('#', ''), radix: 16);
  return Color.fromRGBO(
    (value >> 16) & 0xFF,
    (value >> 8) & 0xFF,
    value & 0xFF,
    opacity,
  );
}
