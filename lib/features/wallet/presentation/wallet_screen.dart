
import 'package:flutter/material.dart';
import '../../../core/network/backend_api_service.dart';
import 'purchase_points_screen.dart';
import 'gift_history_screen.dart';
import 'transaction_history_screen.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  static const Color background = Color(0xff090711);
  static const Color purple = Color(0xff8B5CF6);
  static const Color gold = Color(0xffFFD166);
  static const Color surface = Color(0xff171225);
int freePoints = 0;
int premiumPoints = 0;
int creatorEarningsCents = 0;

bool isLoading = true;
String? walletError;
Future<void> loadWallet() async {
  try {
    final response = await BackendApiService.post(
      endpoint: '/wallet',
      body: {},
    );

    if (!mounted) return;

    setState(() {
      freePoints = response['freePoints'] as int;
      premiumPoints = response['premiumPoints'] as int;
      creatorEarningsCents =
          response['creatorEarningsCents'] as int;
      isLoading = false;
      walletError = null;
    });
  } catch (e) {
    if (!mounted) return;

    setState(() {
      isLoading = false;
      walletError = 'تعذر تحميل المحفظة';
    });
  }
}
@override
void initState() {
  super.initState();
  loadWallet();
}
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'المحفظة',
          style: TextStyle(
            color: gold,
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(),
          if (isLoading)
  const Padding(
    padding: EdgeInsets.all(20),
    child: Center(child: CircularProgressIndicator()),
  ),

if (walletError != null)
  Padding(
    padding: const EdgeInsets.all(16),
    child: Text(
      walletError!,
      style: const TextStyle(color: Colors.redAccent),
    ),
  ),
            const SizedBox(height: 22),

            _buildBalanceCard(
              title: 'النقاط المجانية',
              balance: freePoints.toString(),
              description: 'تُكتسب من الإعلانات والمهام والألعاب',
              icon: Icons.stars_rounded,
              color: Colors.lightBlueAccent,
            ),

            const SizedBox(height: 16),

            _buildBalanceCard(
              title: 'النقاط المدفوعة',
              balance: premiumPoints.toString(),
              description: 'تُشترى بالمال وتُستخدم للهدايا والمزايا',
              icon: Icons.diamond_rounded,
              color: gold,
            ),

            const SizedBox(height: 16),

            _buildBalanceCard(
              title: 'أرباح صُنّاع المحتوى',
              balance: (creatorEarningsCents / 100).toStringAsFixed(2),
              description: 'أرباحك من الهدايا المستلمة',
              icon: Icons.account_balance_wallet_rounded,
              color: Colors.greenAccent,
              suffix: 'USD',
            ),

            const SizedBox(height: 24),

            const Text(
              'إدارة المحفظة',
              style: TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 14),

            _buildActionButton(
              context: context,
              icon: Icons.add_circle_outline,
              title: 'شراء النقاط المدفوعة',
              subtitle: 'اشحن رصيدك واستمتع بالمزايا',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        const PurchasePointsScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            _buildActionButton(
              context: context,
              icon: Icons.card_giftcard,
              title: 'سجل الهدايا',
              subtitle: 'تابع الهدايا التي أرسلتها واستلمتها',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        const GiftHistoryScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            _buildActionButton(
              context: context,
              icon: Icons.payments_outlined,
              title: 'سحب الأرباح',
              subtitle: 'إدارة أرباحك وطلبات السحب',
              onTap: () {
                _showComingSoon(context);
              },
            ),

            const SizedBox(height: 12),

            _buildActionButton(
              context: context,
              icon: Icons.history,
              title: 'سجل المعاملات',
              subtitle: 'راجع جميع عمليات المحفظة',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        const TransactionHistoryScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 28),

            const Center(
              child: Text(
                'RAYID PAY',
                style: TextStyle(
                  color: Colors.white30,
                  fontSize: 13,
                  letterSpacing: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('هذه الخدمة قيد التطوير'),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xff302052),
            Color(0xff171225),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: purple.withOpacity(0.5),
        ),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.account_balance_wallet_rounded,
            color: gold,
            size: 42,
          ),
          SizedBox(height: 12),
          Text(
            'محفظتك في RAYID',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'إدارة نقاطك وأرباحك من مكان واحد',
            style: TextStyle(
              color: Colors.white60,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard({
    required String title,
    required String balance,
    required String description,
    required IconData icon,
    required Color color,
    String? suffix,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withOpacity(0.35),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              icon,
              color: color,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      balance,
                      style: TextStyle(
                        color: color,
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (suffix != null) ...[
                      const SizedBox(width: 7),
                      Text(
                        suffix,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                      ),
                    ] else ...[
                      const SizedBox(width: 7),
                      Text(
                        'نقطة',
                        style: TextStyle(
                          color: color,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(
                    color: Colors.white38,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 17,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white10,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: gold,
                size: 25,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: Colors.white38,
                size: 15,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
