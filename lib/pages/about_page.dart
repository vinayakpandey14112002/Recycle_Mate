import 'package:flutter/material.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1FFF4),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        title: const Text('About RecycleMate'),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Why RecycleMate?',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2E7D32),
                ),
              ),
              SizedBox(height: 16),
              Text(
                'RecycleMate is more than just a recycling app — it’s a movement to make eco-friendly living easy, rewarding, and fun.',
                style: TextStyle(fontSize: 16),
              ),
              SizedBox(height: 32),

              Text(
                '🌍 Key Features',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF388E3C),
                ),
              ),
              SizedBox(height: 12),
              BulletPoint(text: 'Scan recyclable items using your phone.'),
              BulletPoint(text: 'Earn eco-points for every recycled item.'),
              BulletPoint(text: 'Redeem points for rewards, discounts, or donations.'),
              BulletPoint(text: 'Track your recycling stats and impact.'),
              BulletPoint(text: 'Discover nearby recycling centers.'),
              SizedBox(height: 32),

              Text(
                '🌟 Benefits to You',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF388E3C),
                ),
              ),
              SizedBox(height: 12),
              BulletPoint(text: 'Get rewarded for doing good.'),
              BulletPoint(text: 'Join a growing eco-conscious community.'),
              BulletPoint(text: 'Learn new ways to live sustainably.'),
              BulletPoint(text: 'Make real environmental impact — one item at a time.'),
              SizedBox(height: 32),

              Text(
                '🚀 Join Us Today!',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2E7D32),
                ),
              ),
              SizedBox(height: 10),
              Text(
                'Whether you’re just starting your green journey or already living sustainably, RecycleMate makes it easier and more fun than ever.',
                style: TextStyle(fontSize: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BulletPoint extends StatelessWidget {
  final String text;

  const BulletPoint({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(fontSize: 18)),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 16))),
        ],
      ),
    );
  }
}
