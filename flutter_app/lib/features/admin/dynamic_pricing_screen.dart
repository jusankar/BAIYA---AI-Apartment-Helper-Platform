import 'package:flutter/material.dart';

/// Section 8.8 & 9.2: Admin Dynamic Pricing & Platform Fee Configuration Screen
class DynamicPricingScreen extends StatefulWidget {
  const DynamicPricingScreen({super.key});

  @override
  State<DynamicPricingScreen> createState() => _DynamicPricingScreenState();
}

class _DynamicPricingScreenState extends State<DynamicPricingScreen> {
  double _baseCharge = 15.0;
  double _timeRate = 1.0;
  double _travelRate = 10.0;
  double _weightRate = 2.0;
  String _platformFeeModel = 'fixed';
  double _platformFeeFixed = 5.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dynamic AI Pricing & Platform Fees')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Deterministic Pricing Parameters',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          TextFormField(
            initialValue: _baseCharge.toString(),
            decoration: const InputDecoration(labelText: 'Base Charge (₹)'),
            onChanged: (v) => _baseCharge = double.tryParse(v) ?? 15.0,
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: _timeRate.toString(),
            decoration: const InputDecoration(labelText: 'Time Rate (₹ / minute)'),
            onChanged: (v) => _timeRate = double.tryParse(v) ?? 1.0,
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: _travelRate.toString(),
            decoration: const InputDecoration(labelText: 'Travel Rate (₹ / km)'),
            onChanged: (v) => _travelRate = double.tryParse(v) ?? 10.0,
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: _weightRate.toString(),
            decoration: const InputDecoration(labelText: 'Weight Rate (₹ / kg > 2kg)'),
            onChanged: (v) => _weightRate = double.tryParse(v) ?? 2.0,
          ),
          const SizedBox(height: 24),
          DropdownButtonFormField<String>(
            value: _platformFeeModel,
            decoration: const InputDecoration(labelText: 'Platform Fee Model'),
            items: const [
              DropdownMenuItem(value: 'fixed', child: Text('Fixed Fee per Work Order')),
              DropdownMenuItem(value: 'percentage', child: Text('Percentage Fee (%)')),
              DropdownMenuItem(value: 'subscription', child: Text('Monthly Subscription')),
            ],
            onChanged: (val) => setState(() => _platformFeeModel = val ?? 'fixed'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: _platformFeeFixed.toString(),
            decoration: const InputDecoration(labelText: 'Platform Fee Value (₹)'),
            onChanged: (v) => _platformFeeFixed = double.tryParse(v) ?? 5.0,
          ),
        ],
      ),
    );
  }
}
