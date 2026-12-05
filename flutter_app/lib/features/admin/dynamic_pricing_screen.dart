import 'package:flutter/material.dart';

/// Section 8.8 & 9.2: Admin Dynamic Pricing & Platform Fee Configuration Screen
class DynamicPricingScreen extends StatefulWidget {
  const DynamicPricingScreen({super.key});

  @override
  State<DynamicPricingScreen> createState() => _DynamicPricingScreenState();
}

class _DynamicPricingScreenState extends State<DynamicPricingScreen> {
  double _baseCharge = 20;
  double _timeRatePerMin = 1.5;
  double _distanceRatePerKm = 12;
  double _weightRatePerKg = 2.5;
  double _platformFeeFixed = 5;
  double _minimumPay = 25;
  int _ruleVersion = 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Admin · AI Pricing & Fees',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI Dynamic Pricing Rule Engine (v$_ruleVersion)',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Configure base charge, time, travel distance, weight, and platform fee parameters:',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 16),
                _buildSliderRow(
                  label: 'Base Charge per Request',
                  valueText: '₹${_baseCharge.toStringAsFixed(0)}',
                  value: _baseCharge,
                  min: 10,
                  max: 50,
                  onChanged: (v) => setState(() => _baseCharge = v),
                ),
                _buildSliderRow(
                  label: 'Time Rate per Minute',
                  valueText: '₹${_timeRatePerMin.toStringAsFixed(2)}/min',
                  value: _timeRatePerMin,
                  min: 0.5,
                  max: 5.0,
                  onChanged: (v) => setState(() => _timeRatePerMin = v),
                ),
                _buildSliderRow(
                  label: 'Travel Distance Rate per KM',
                  valueText: '₹${_distanceRatePerKm.toStringAsFixed(0)}/km',
                  value: _distanceRatePerKm,
                  min: 5,
                  max: 30,
                  onChanged: (v) => setState(() => _distanceRatePerKm = v),
                ),
                _buildSliderRow(
                  label: 'Weight Charge per KG (>5kg)',
                  valueText: '₹${_weightRatePerKg.toStringAsFixed(1)}/kg',
                  value: _weightRatePerKg,
                  min: 1,
                  max: 10,
                  onChanged: (v) => setState(() => _weightRatePerKg = v),
                ),
                _buildSliderRow(
                  label: 'Platform Fee per Completed Order',
                  valueText: '₹${_platformFeeFixed.toStringAsFixed(0)}',
                  value: _platformFeeFixed,
                  min: 0,
                  max: 25,
                  onChanged: (v) => setState(() => _platformFeeFixed = v),
                ),
                _buildSliderRow(
                  label: 'Minimum Baiya Payment',
                  valueText: '₹${_minimumPay.toStringAsFixed(0)}',
                  value: _minimumPay,
                  min: 15,
                  max: 100,
                  onChanged: (v) => setState(() => _minimumPay = v),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      setState(() => _ruleVersion++);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Saved AI Pricing Rule v$_ruleVersion (Base: ₹${_baseCharge.toInt()}, Time: ₹${_timeRatePerMin.toStringAsFixed(1)}/m, Fee: ₹${_platformFeeFixed.toInt()})',
                          ),
                          backgroundColor: const Color(0xFF16A34A),
                        ),
                      );
                    },
                    icon: const Icon(Icons.save_outlined),
                    label: const Text(
                      'Save New Pricing Rule Version',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliderRow({
    required String label,
    required String valueText,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
              Text(
                valueText,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            activeColor: const Color(0xFF0F172A),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
