import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Module 3 (Section 7): Admin Operational & Financial Control Dashboard (10 Summary Cards)
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final kpis = [
      {'title': 'Total Apartments', 'value': '2'},
      {'title': 'Total House Owners', 'value': '28'},
      {'title': 'Total Baiyas', 'value': '2'},
      {'title': "Today's Requests", 'value': '5'},
      {'title': 'Pending Requests', 'value': '4'},
      {'title': 'Completed Requests', 'value': '62'},
      {'title': 'Monthly Baiya Earnings', 'value': '₹7,970'},
      {'title': 'Monthly Platform Revenue', 'value': '₹310'},
      {'title': 'Pending Baiya Payments', 'value': '₹2,350'},
      {'title': 'Outstanding Owner Bills', 'value': '₹765'},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('BAIYA Admin Control Center'),
        actions: [
          TextButton.icon(
            onPressed: () => context.push('/admin/pricing'),
            icon: const Icon(Icons.tune),
            label: const Text('AI Pricing Config'),
          ),
        ],
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.6,
        ),
        itemCount: kpis.length,
        itemBuilder: (context, index) {
          final item = kpis[index];
          return Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    item['title']!,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item['value']!,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
