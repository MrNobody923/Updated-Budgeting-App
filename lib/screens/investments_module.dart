import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class InvestmentsModule extends StatefulWidget {
  const InvestmentsModule({super.key});

  @override
  State<InvestmentsModule> createState() => _InvestmentsModuleState();
}

class _InvestmentsModuleState extends State<InvestmentsModule> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<Map<String, dynamic>> _investments = [];
  double _totalInvestments = 0.0;
  bool _isLoading = true;

  String _formatCurrency(double amount) {
    String parts = amount.toStringAsFixed(2);
    List<String> split = parts.split('.');
    String integerPart = split[0];
    String decimalPart = split[1];
    
    RegExp reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    String result = integerPart.replaceAllMapped(reg, (Match m) => '${m[1]},');
    
    return '₱ $result.$decimalPart';
  }

  @override
  void initState() {
    super.initState();
    _refreshInvestments();
  }

  Future<void> _refreshInvestments() async {
    setState(() => _isLoading = true);
    final data = await _dbHelper.queryAllInvestments();
    double total = 0;
    for (var item in data) {
      total += (item['amount'] as num).toDouble();
    }
    setState(() {
      _investments = data;
      _totalInvestments = total;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Investments', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(onPressed: _refreshInvestments, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.purple[700]!, Colors.purple[400]!],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Investment Portfolio', style: TextStyle(color: Colors.white70, fontSize: 16)),
                      const SizedBox(height: 8),
                      Text(_formatCurrency(_totalInvestments), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      const Text('+ 0.0% all time', style: TextStyle(color: Colors.greenAccent, fontSize: 14, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
                const Text('Your Investments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                _investments.isEmpty 
                  ? const Center(child: Text('No investments yet.'))
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _investments.length,
                      itemBuilder: (context, index) {
                        final item = _investments[index];
                        return _buildInvestmentItem(
                          item['type'] == 'Crypto' ? Icons.currency_bitcoin : Icons.pie_chart,
                          item['title'] ?? 'Investment',
                          item['type'] ?? 'Mutual Fund',
                          _formatCurrency((item['amount'] as num).toDouble()),
                        );
                      },
                    ),
                const SizedBox(height: 30),
                const Text('Explore Investments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                _buildInvestmentOption(Icons.pie_chart, 'Mutual Funds', 'Diversified professional management'),
                _buildInvestmentOption(Icons.show_chart, 'Stocks', 'Directly invest in companies'),
                _buildInvestmentOption(Icons.currency_bitcoin, 'Crypto', 'High risk, high reward'),
              ],
            ),
          ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddInvestmentDialog,
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddInvestmentDialog() {
    String title = '';
    double amount = 0.0;
    String type = 'Mutual Fund';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Investment'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                decoration: const InputDecoration(labelText: 'Investment Name'),
                onChanged: (val) => title = val,
              ),
              TextField(
                decoration: const InputDecoration(labelText: 'Amount'),
                keyboardType: TextInputType.number,
                onChanged: (val) => amount = double.tryParse(val) ?? 0.0,
              ),
              DropdownButton<String>(
                value: type,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(value: 'Mutual Fund', child: Text('Mutual Fund')),
                  DropdownMenuItem(value: 'Stocks', child: Text('Stocks')),
                  DropdownMenuItem(value: 'Crypto', child: Text('Crypto')),
                ],
                onChanged: (val) => setDialogState(() => type = val!),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (title.isNotEmpty && amount > 0) {
                  // 1. Deduct from wallet by creating an expense transaction
                  await _dbHelper.insertTransaction({
                    'title': 'Invested in $title ($type)',
                    'amount': amount,
                    'isExpense': 1,
                    'date': DateTime.now().toString(),
                  });

                  // 2. Add to investments table
                  await _dbHelper.insertInvestment({
                    'title': title,
                    'amount': amount,
                    'type': type,
                  });

                  if (context.mounted) {
                    Navigator.pop(context);
                  }
                  _refreshInvestments();
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInvestmentItem(IconData icon, String title, String subtitle, String amount) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.purple[50], borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: Colors.purple),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: Text(amount, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      ),
    );
  }

  Widget _buildInvestmentOption(IconData icon, String title, String subtitle) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.purple[50], borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: Colors.purple),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
