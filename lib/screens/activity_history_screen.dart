import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class ActivityHistoryScreen extends StatelessWidget {
  final List<Map<String, dynamic>> activities;
  final String Function(double) formatCurrency;

  const ActivityHistoryScreen({
    super.key,
    required this.activities,
    required this.formatCurrency,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity History', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: activities.length,
        itemBuilder: (context, index) {
          final activity = activities[index];
          final bool isExpense = activity['isExpense'] == 1;
          final String type = activity['activityType'] ?? 'Activity';
          
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(vertical: 4),
            leading: CircleAvatar(
              backgroundColor: _getColorForType(type).withValues(alpha: 0.1),
              child: Icon(_getIconForType(type), color: _getColorForType(type), size: 20),
            ),
            title: Text(activity['title'] ?? 'Untitled', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${activity['date']?.split(' ')[0]} • $type'),
            trailing: Text(
              '${isExpense ? '-' : '+'} ${formatCurrency((activity['amount'] as num).toDouble())}',
              style: TextStyle(
                color: isExpense ? Colors.red : Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        },
      ),
    );
  }

  IconData _getIconForType(String type) {
    switch (type) {
      case 'Transaction': return Icons.payment;
      case 'Goal Created': return Icons.flag;
      case 'Savings': return Icons.account_balance_wallet;
      case 'Bill': return Icons.receipt_long;
      case 'Investment': return Icons.trending_up;
      default: return Icons.history;
    }
  }

  Color _getColorForType(String type) {
    switch (type) {
      case 'Transaction': return Colors.orange;
      case 'Goal Created': return Colors.pink;
      case 'Savings': return Colors.blue;
      case 'Bill': return Colors.red;
      case 'Investment': return Colors.purple;
      default: return Colors.grey;
    }
  }
}
