
import 'package:flutter/material.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState
    extends State<TransactionHistoryScreen> {
  static const Color background = Color(0xff090711);
  static const Color purple = Color(0xff8B5CF6);
  static const Color gold = Color(0xffFFD166);
  static const Color surface = Color(0xff171225);
  static const Color muted = Color(0xffA7A1B5);

  String selectedFilter = 'الكل';

  final List<String> filters = [
    'الكل',
    'شراء النقاط',
    'الهدايا',
    'الأرباح',
    'السحب',
  ];

  // بيانات تجريبية للعرض فقط.
  // لاحقاً نستبدلها ببيانات حقيقية من Backend وFirestore.
  final List<Map<String, dynamic>> transactions = [
    {
      'title': 'شراء نقاط',
      'description': 'شراء نقاط RAYID',
      'amount': '+500 نقطة',
      'date': 'بيانات تجريبية',
      'type': 'شراء النقاط',
      'status': 'مكتملة',
      'isPositive': true,
      'icon': Icons.add_card_rounded,
    },
    {
      'title': 'إرسال هدية',
      'description': 'إرسال هدية داخل الغرفة',
      'amount': '-100 نقطة',
      'date': 'بيانات تجريبية',
      'type': 'الهدايا',
      'status': 'مكتملة',
      'isPositive': false,
      'icon': Icons.card_giftcard_rounded,
    },
    {
      'title': 'أرباح هدية مستلمة',
      'description': 'أرباح من هدية مستلمة',
      'amount': '+5.00 USD',
      'date': 'بيانات تجريبية',
      'type': 'الأرباح',
      'status': 'قيد المراجعة',
      'isPositive': true,
      'icon': Icons.account_balance_wallet_rounded,
    },
    {
      'title': 'طلب سحب أرباح',
      'description': 'طلب تحويل الأرباح',
      'amount': '20.00 USD',
      'date': 'بيانات تجريبية',
      'type': 'السحب',
      'status': 'قيد التطوير',
      'isPositive': false,
      'icon': Icons.payments_rounded,
    },
  ];

  List<Map<String, dynamic>> get filteredTransactions {
    if (selectedFilter == 'الكل') {
      return transactions;
    }

    return transactions
        .where((transaction) => transaction['type'] == selectedFilter)
        .toList();
  }

  Color statusColor(String status) {
    switch (status) {
      case 'مكتملة':
        return const Color(0xff4ADE80);
      case 'قيد المراجعة':
        return gold;
      default:
        return muted;
    }
  }

  Color amountColor(bool isPositive) {
    return isPositive
        ? const Color(0xff4ADE80)
        : const Color(0xffFF6B81);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: background,
        appBar: AppBar(
          backgroundColor: background,
          elevation: 0,
          centerTitle: true,
          title: const Text(
            'سجل المعاملات',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        body: SafeArea(
          child: Column(
            children: [
              _buildIntro(),
              _buildFilters(),
              Expanded(
                child: filteredTransactions.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: filteredTransactions.length,
                        itemBuilder: (context, index) {
                          return _buildTransactionCard(
                            filteredTransactions[index],
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIntro() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: purple.withOpacity(0.35),
        ),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.receipt_long_rounded,
            color: gold,
            size: 34,
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'كل عمليات محفظتك في مكان واحد',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'راجع عمليات شراء النقاط والهدايا والأرباح والسحب.',
                  style: TextStyle(
                    color: muted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isSelected = selectedFilter == filter;

          return GestureDetector(
            onTap: () {
              setState(() {
                selectedFilter = filter;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 17),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? purple : surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isSelected
                      ? purple
                      : Colors.white.withOpacity(0.08),
                ),
              ),
              child: Text(
                filter,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight:
                      isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTransactionCard(
    Map<String, dynamic> transaction,
  ) {
    final bool isPositive = transaction['isPositive'] as bool;
    final String status = transaction['status'] as String;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.06),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: purple.withOpacity(0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              transaction['icon'] as IconData,
              color: gold,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction['title'] as String,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  transaction['description'] as String,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  transaction['date'] as String,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  status,
                  style: TextStyle(
                    color: statusColor(status),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            transaction['amount'] as String,
            textAlign: TextAlign.left,
            style: TextStyle(
              color: amountColor(isPositive),
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              color: purple.withOpacity(0.8),
              size: 65,
            ),
            const SizedBox(height: 18),
            const Text(
              'لا توجد معاملات',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'لا توجد عمليات ضمن هذا التصنيف حالياً.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: muted,
                fontSize: 12,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
