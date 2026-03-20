import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class GoalsModule extends StatefulWidget {
  const GoalsModule({super.key});

  @override
  State<GoalsModule> createState() => _GoalsModuleState();
}

class _GoalsModuleState extends State<GoalsModule> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<Map<String, dynamic>> _goals = [];
  bool _isLoading = true;

  String _formatCurrency(double amount) {
    String parts = amount.toStringAsFixed(0);
    RegExp reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    String result = parts.replaceAllMapped(reg, (Match m) => '${m[1]},');
    return '₱ $result';
  }

  @override
  void initState() {
    super.initState();
    _refreshGoals();
  }

  Future<void> _refreshGoals() async {
    setState(() => _isLoading = true);
    final data = await _dbHelper.queryAllGoals();
    setState(() {
      _goals = data;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Goals', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(onPressed: _refreshGoals, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(20.0),
            children: [
              const Text(
                'Your Savings Goals',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              _goals.isEmpty 
                ? const Center(child: Text('No goals yet.'))
                : Column(
                    children: _goals.map((goal) {
                      double current = (goal['currentAmount'] as num).toDouble();
                      double target = (goal['targetAmount'] as num).toDouble();
                      double progress = target > 0 ? current / target : 0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: _buildGoalCard(
                          goal['id'],
                          goal['title'] ?? 'Goal',
                          '${_formatCurrency(current)} / ${_formatCurrency(target)}',
                          progress,
                          Color(goal['colorValue'] ?? Colors.blue.value),
                        ),
                      );
                    }).toList(),
                  ),
              const SizedBox(height: 30),
              ElevatedButton.icon(
                onPressed: _showAddGoalDialog,
                icon: const Icon(Icons.add_task),
                label: const Text('Add New Goal'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 56),
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
    );
  }

  void _showAddGoalDialog() {
    String title = '';
    double target = 0.0;
    double current = 0.0;
    Color selectedColor = Colors.pink;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Savings Goal'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: const InputDecoration(labelText: 'Goal Title (e.g. New Car)'),
              onChanged: (val) => title = val,
            ),
            TextField(
              decoration: const InputDecoration(labelText: 'Target Amount'),
              keyboardType: TextInputType.number,
              onChanged: (val) => target = double.tryParse(val) ?? 0.0,
            ),
            TextField(
              decoration: const InputDecoration(labelText: 'Initial Amount'),
              keyboardType: TextInputType.number,
              onChanged: (val) => current = double.tryParse(val) ?? 0.0,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (title.isNotEmpty && target > 0) {
                // 1. Deduct initial amount from wallet if > 0
                if (current > 0) {
                  await _dbHelper.insertTransaction({
                    'title': 'Initial allocation for $title goal',
                    'amount': current,
                    'isExpense': 1,
                    'date': DateTime.now().toString(),
                  });
                }

                // 2. Insert goal
                await _dbHelper.insertGoal({
                  'title': title,
                  'targetAmount': target,
                  'currentAmount': current,
                  'colorValue': selectedColor.value,
                });

                if (context.mounted) {
                  Navigator.pop(context);
                }
                _refreshGoals();
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalCard(int id, String title, String progressText, double progress, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const Icon(Icons.flag, color: Colors.grey),
            ],
          ),
          const SizedBox(height: 12),
          Text(progressText, style: TextStyle(color: Colors.grey[600])),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            backgroundColor: color.withValues(alpha: 0.1),
            color: color,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      ),
    );
  }
}
