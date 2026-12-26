
import 'package:flutter/material.dart';

class PurchasePointsScreen extends StatefulWidget {
  const PurchasePointsScreen({super.key});

  @override
  State<PurchasePointsScreen> createState() =>
      _PurchasePointsScreenState();
}

class _PurchasePointsScreenState extends State<PurchasePointsScreen> {
  int selectedIndex = 3;

  final Color backgroundColor = const Color(0xFF090711);
  final Color purpleColor = const Color(0xFF8B5CF6);
  final Color goldColor = const Color(0xFFFFD166);
  final Color cardColor = const Color(0xFF171225);

  final List<Map<String, dynamic>> packages = [
    {'points': 20, 'price': '\$0.29'},
    {'points': 65, 'price': '\$0.99'},
    {'points': 130, 'price': '\$1.99'},
    {'points': 330, 'price': '\$4.99'},
    {'points': 660, 'price': '\$9.99'},
    {'points': 1321, 'price': '\$19.99'},
    {'points': 3303, 'price': '\$49.99'},
    {'points': 6607, 'price': '\$99.99'},
  ];

  void showPaymentNotice() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: cardColor,
          title: const Text(
            'الشراء غير متاح حالياً',
            style: TextStyle(color: Colors.white),
          ),
          content: const Text(
            'سيتم تفعيل شراء النقاط بعد ربط Google Play Billing '
            'وتجهيز نظام التحقق من عمليات الدفع.',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'حسناً',
                style: TextStyle(color: goldColor),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedPackage = packages[selectedIndex];

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('شراء النقاط'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  colors: [
                    purpleColor.withOpacity(0.35),
                    cardColor,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(
                  color: purpleColor.withOpacity(0.5),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.diamond,
                    color: goldColor,
                    size: 42,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'نقاط RAYID المدفوعة',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'استخدم نقاطك المدفوعة لإرسال الهدايا '
                    'ودعم صناع المحتوى وشراء المميزات الحصرية.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'اختر باقة النقاط',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: packages.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.35,
              ),
              itemBuilder: (context, index) {
                final package = packages[index];
                final isSelected = selectedIndex == index;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      selectedIndex = index;
                    });
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? goldColor
                            : Colors.white12,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.diamond,
                          color: isSelected
                              ? goldColor
                              : purpleColor,
                          size: 27,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${package['points']} نقطة',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          package['price'],
                          style: TextStyle(
                            color: isSelected
                                ? goldColor
                                : Colors.white70,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            const Text(
              'الأسعار المعروضة تقديرية للتصميم وليست أسعار شراء فعلية. '
              'السعر النهائي سيحدده متجر Google Play حسب البلد.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white54,
                fontSize: 11,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Text(
                    'الباقة المختارة',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${selectedPackage['points']} نقطة',
                    style: TextStyle(
                      color: goldColor,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    selectedPackage['price'],
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: showPaymentNotice,
                style: ElevatedButton.styleFrom(
                  backgroundColor: purpleColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'متابعة الشراء',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
