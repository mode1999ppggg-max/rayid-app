
import 'package:flutter/material.dart';

class GiftHistoryScreen extends StatelessWidget {
  const GiftHistoryScreen({super.key});

  static const Color backgroundColor = Color(0xFF090711);
  static const Color surfaceColor = Color(0xFF171225);
  static const Color purpleColor = Color(0xFF8B5CF6);
  static const Color goldColor = Color(0xFFFFD166);

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: backgroundColor,
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Text(
            'سجل الهدايا',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          bottom: const TabBar(
            indicatorColor: goldColor,
            labelColor: goldColor,
            unselectedLabelColor: Colors.white54,
            tabs: [
              Tab(text: 'الهدايا المرسلة'),
              Tab(text: 'الهدايا المستلمة'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _EmptyGiftHistory(
              icon: Icons.card_giftcard,
              title: 'لا توجد هدايا مرسلة',
              description: 'الهدايا التي ترسلها داخل الغرف ستظهر هنا',
            ),
            _EmptyGiftHistory(
              icon: Icons.redeem,
              title: 'لا توجد هدايا مستلمة',
              description: 'الهدايا التي تستلمها من المستخدمين ستظهر هنا',
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyGiftHistory extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _EmptyGiftHistory({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.card_giftcard,
              size: 64,
              color: GiftHistoryScreen.purpleColor,
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
