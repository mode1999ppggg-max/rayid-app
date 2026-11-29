import 'package:flutter/material.dart';
import '../../../core/localization/app_strings.dart';

class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xff090711),
      body: Center(
        child: Text(
          'RAYID WALLET',
          style: TextStyle(
            color: Color(0xffFFD166),
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
