import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import 'activity_history_screen.dart';

class DashboardModule extends StatefulWidget {
  const DashboardModule({super.key});

  @override
  State<DashboardModule> createState() => _DashboardModuleState();
}

class _DashboardModuleState extends State<DashboardModule> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  double _totalBalance = 0.0;
  List<Map<String, dynamic>> _allActivities = [];
  Map<String, double> _summaryData = {
    'Balance': 0,
    'Savings': 0,
    'Investments': 0,
    'Expenses': 0,
  };
  bool _isLoading = true;
  late Timer _timer;
  late DateTime _currentTime;
  int _touchedIndex = -1;
  bool _showAllPercentages = false;

  @override
  void initState() {
    super.initState();
    _currentTime = DateTime.now();
    _refreshData();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() => _currentTime = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _refreshData() async {
    setState(() => _isLoading = true);
    final balance = await _dbHelper.getTotalBalance();
    final activities = await _dbHelper.getAllActivities();
    final summary = await _dbHelper.getSummaryData();
    if (mounted) {
      setState(() {
        _totalBalance = balance;
        _allActivities = activities;
        _summaryData = summary;
        _isLoading = false;
      });
    }
  }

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
  Widget build(BuildContext context) {
    String formattedDateTime = DateFormat('EEEE, MMMM d, y | hh:mm:ss a').format(_currentTime);

    return Scaffold(
      appBar: AppBar(
        title: const Text('GoSave', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Reset All Data?'),
                  content: const Text('This will permanently delete all your transactions, savings, goals, and investments. This action cannot be undone.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true), 
                      child: const Text('Reset Everything', style: TextStyle(color: Colors.red))
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                await _dbHelper.clearAllData();
                _refreshData();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('All data has been cleared.'))
                  );
                }
              }
            }, 
            icon: const Icon(Icons.delete_sweep, color: Colors.redAccent),
            tooltip: 'Clear All Data',
          ),
          IconButton(onPressed: _refreshData, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 10, right: 5),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: GestureDetector(
              onTapDown: (_) => HapticFeedback.lightImpact(),
              child: Container(
                height: 60,
                width: 60,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.green.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: FloatingActionButton(
                  onPressed: _showAddTransactionDialog,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  highlightElevation: 0,
                  child: const Icon(Icons.add, color: Colors.green, size: 32),
                ),
              ),
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _refreshData,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Hi, Vincent!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              Text(formattedDateTime, style: TextStyle(fontSize: 13, color: Colors.grey[600])),
              const SizedBox(height: 20),
              _buildBalanceCard(),
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Financial Overview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text(
                    'Hold card for %',
                    style: TextStyle(fontSize: 12, color: Colors.green[700], fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildInteractiveOverviewCard(),
              const SizedBox(height: 30),
              _buildTransactionHeader(),
              _buildTransactionList(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInteractiveOverviewCard() {
    double total = _summaryData.values.fold(0, (sum, val) => sum + val);

    return GestureDetector(
      onLongPressStart: (_) {
        HapticFeedback.mediumImpact();
        setState(() => _showAllPercentages = true);
      },
      onLongPressEnd: (_) => setState(() => _showAllPercentages = false),
      onLongPressCancel: () => setState(() => _showAllPercentages = false),
      child: Container(
        height: 260,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 20, offset: const Offset(0, 10)),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              flex: 5,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      pieTouchData: PieTouchData(
                        touchCallback: (FlTouchEvent event, pieTouchResponse) {
                          if (event is FlTapUpEvent && pieTouchResponse?.touchedSection != null) {
                            HapticFeedback.selectionClick();
                            setState(() => _touchedIndex = pieTouchResponse!.touchedSection!.touchedSectionIndex);
                          }
                        },
                      ),
                      sectionsSpace: 4,
                      centerSpaceRadius: 55,
                      sections: [
                        _buildSection(0, 'Balance', _summaryData['Balance']!, Colors.green, total),
                        _buildSection(1, 'Savings', _summaryData['Savings']!, Colors.blue, total),
                        _buildSection(2, 'Investments', _summaryData['Investments']!, Colors.purple, total),
                        _buildSection(3, 'Expenses', _summaryData['Expenses']!, Colors.red, total),
                      ],
                    ),
                  ),
                  _buildCenterText(total),
                ],
              ),
            ),
            VerticalDivider(width: 1, thickness: 1, indent: 40, endIndent: 40, color: Colors.grey.withValues(alpha: 0.2)),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLegendButton('Balance', Colors.green, 0),
                    _buildLegendButton('Savings', Colors.blue, 1),
                    _buildLegendButton('Investments', Colors.purple, 2),
                    _buildLegendButton('Expenses', Colors.red, 3),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterText(double total) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            _showAllPercentages ? "Overview" : (_touchedIndex == -1 ? "Overview" : _getLabelByIndex(_touchedIndex)),
            key: ValueKey("lbl_$_touchedIndex\_$_showAllPercentages"),
            style: TextStyle(fontSize: 12, color: Colors.grey[500], fontWeight: FontWeight.w600),
          ),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
          child: Text(
            _showAllPercentages 
              ? "All Data" 
              : (_touchedIndex == -1 ? "Details" : "${((_getValueByIndex(_touchedIndex) / (total > 0 ? total : 1)) * 100).toStringAsFixed(1)}%"),
            key: ValueKey("pct_$_touchedIndex\_$_showAllPercentages"),
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
        ),
      ],
    );
  }

  Widget _buildLegendButton(String label, Color color, int index) {
    bool isSelected = _touchedIndex == index;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _touchedIndex = index);
      },
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? Colors.black : Colors.grey[600],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  PieChartSectionData _buildSection(int index, String label, double value, Color color, double total) {
    final isTouched = index == _touchedIndex;
    final showBadge = _showAllPercentages;
    final radius = isTouched ? 28.0 : 20.0;
    final double percentage = total > 0 ? (value / total * 100) : 0;

    return PieChartSectionData(
      color: color,
      value: value > 0 ? value : 0.1,
      radius: radius,
      showTitle: false,
      badgeWidget: showBadge ? _buildFloatingBadge(label, '${percentage.toStringAsFixed(1)}%', color) : null,
      badgePositionPercentageOffset: 1.45,
    );
  }

  Widget _buildFloatingBadge(String label, String percentage, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: color.withValues(alpha: 0.5), width: 1),
      ),
      child: Text(
        percentage,
        style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.bold),
      ),
    );
  }

  String _getLabelByIndex(int index) => ['Balance', 'Savings', 'Investments', 'Expenses'][index];
  double _getValueByIndex(int index) => [
    _summaryData['Balance'] ?? 0,
    _summaryData['Savings'] ?? 0,
    _summaryData['Investments'] ?? 0,
    _summaryData['Expenses'] ?? 0
  ][index];

  Widget _buildBalanceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Colors.green[700]!, Colors.green[400]!]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Total Balance', style: TextStyle(color: Colors.white70)),
          Text(_formatCurrency(_totalBalance), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          Row(
            children: [
              _buildHeaderAction(Icons.add_circle_outline, 'Deposit', _showDepositDialog),
              const SizedBox(width: 12),
              _buildHeaderAction(Icons.swap_horiz, 'Move', _showMoveDialog),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderAction(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.mediumImpact();
            onTap();
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2), 
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center, 
              children: [
                Icon(icon, color: Colors.white, size: 18), 
                const SizedBox(width: 8), 
                Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))
              ]
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text('Recent Transactions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => ActivityHistoryScreen(activities: _allActivities, formatCurrency: _formatCurrency))), child: const Text('View All')),
      ],
    );
  }

  Widget _buildTransactionList() {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _allActivities.length > 5 ? 5 : _allActivities.length,
      itemBuilder: (context, index) {
        final activity = _allActivities[index];
        final isExpense = activity['isExpense'] == 1;
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(backgroundColor: Colors.grey[100], child: Icon(isExpense ? Icons.arrow_downward : Icons.arrow_upward, size: 18, color: isExpense ? Colors.red : Colors.green)),
          title: Text(activity['title'] ?? 'Transaction', style: const TextStyle(fontWeight: FontWeight.w500)),
          subtitle: Text(activity['date']?.split(' ')[0] ?? ''),
          trailing: Text('${isExpense ? '-' : '+'} ${_formatCurrency((activity['amount'] as num).toDouble())}', style: TextStyle(color: isExpense ? Colors.red : Colors.green, fontWeight: FontWeight.bold)),
        );
      },
    );
  }

  void _showDepositDialog() {
    double amount = 0.0;
    String destination = 'Wallet';
    int? selectedSavingId;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Deposit Cash'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                decoration: const InputDecoration(labelText: 'Amount'),
                keyboardType: TextInputType.number,
                onChanged: (val) => amount = double.tryParse(val) ?? 0.0,
              ),
              const SizedBox(height: 16),
              const Text('Save to:', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              DropdownButton<String>(
                value: destination,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(value: 'Wallet', child: Text('Wallet')),
                  DropdownMenuItem(value: 'Savings', child: Text('Savings')),
                ],
                onChanged: (val) => setDialogState(() => destination = val!),
              ),
              if (destination == 'Savings') ...[
                const SizedBox(height: 16),
                const Text('Select Savings Account:', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                FutureBuilder<List<Map<String, dynamic>>>(
                  future: _dbHelper.queryAllSavings(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8.0),
                        child: Text('No Savings account found.', style: TextStyle(color: Colors.red, fontSize: 12)),
                      );
                    }
                    final savingsList = snapshot.data!;
                    selectedSavingId ??= savingsList[0]['id'];
                    return DropdownButton<int>(
                      value: selectedSavingId,
                      isExpanded: true,
                      items: savingsList.map((saving) {
                        return DropdownMenuItem<int>(
                          value: saving['id'],
                          child: Text(saving['name'] ?? 'Go Save'),
                        );
                      }).toList(),
                      onChanged: (val) => setDialogState(() => selectedSavingId = val),
                    );
                  },
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (amount > 0) {
                  final messenger = ScaffoldMessenger.of(context);
                  final nav = Navigator.of(context);
                  if (destination == 'Wallet') {
                    await _dbHelper.insertTransaction({
                      'title': 'Cash Deposit',
                      'amount': amount,
                      'isExpense': 0,
                      'date': DateTime.now().toString(),
                    });
                  } else {
                    if (selectedSavingId != null) {
                      await _dbHelper.updateSavingBalance(
                        selectedSavingId!, 
                        amount, 
                        'Direct Deposit'
                      );
                    } else {
                      messenger.showSnackBar(
                        const SnackBar(content: Text('Please select or create a Savings account first.')),
                      );
                      return;
                    }
                  }
                  if (mounted) {
                    nav.pop();
                    _refreshData();
                  }
                }
              },
              child: const Text('Deposit'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showMoveDialog() async {
    final savingsList = await _dbHelper.queryAllSavings();
    if (!mounted) return;
    
    if (savingsList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please create a Savings account first.')),
      );
      return;
    }

    double amount = 0.0;
    int selectedSavingId = savingsList[0]['id'];

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Move to Savings'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Transfer funds from your main wallet to your savings.', style: TextStyle(fontSize: 14)),
              const SizedBox(height: 16),
              TextField(
                decoration: const InputDecoration(labelText: 'Amount'),
                keyboardType: TextInputType.number,
                onChanged: (val) => amount = double.tryParse(val) ?? 0.0,
              ),
              const SizedBox(height: 16),
              const Text('Select Savings Account:', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              DropdownButton<int>(
                value: selectedSavingId,
                isExpanded: true,
                items: savingsList.map((saving) {
                  return DropdownMenuItem<int>(
                    value: saving['id'],
                    child: Text(saving['name'] ?? 'Go Save'),
                  );
                }).toList(),
                onChanged: (val) => setDialogState(() => selectedSavingId = val!),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (amount > 0) {
                  final nav = Navigator.of(context);
                  
                  final selectedAccount = savingsList.firstWhere((s) => s['id'] == selectedSavingId);
                  final accountName = selectedAccount['name'] ?? 'Savings';

                  await _dbHelper.insertTransaction({
                    'title': 'Transfer to $accountName',
                    'amount': amount,
                    'isExpense': 1,
                    'date': DateTime.now().toString(),
                  });
                  await _dbHelper.updateSavingBalance(
                    selectedSavingId, 
                    amount, 
                    'Moved from wallet'
                  );
                  
                  if (mounted) {
                    nav.pop();
                    _refreshData();
                  }
                }
              },
              child: const Text('Move'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddTransactionDialog() {
    String title = '';
    double amount = 0.0;
    int isExpense = 1;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('New Transaction'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                decoration: const InputDecoration(labelText: 'Title'),
                onChanged: (val) => title = val,
              ),
              TextField(
                decoration: const InputDecoration(labelText: 'Amount'),
                keyboardType: TextInputType.number,
                onChanged: (val) => amount = double.tryParse(val) ?? 0.0,
              ),
              DropdownButton<int>(
                value: isExpense,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(value: 1, child: Text('Expense')),
                  DropdownMenuItem(value: 0, child: Text('Income')),
                ],
                onChanged: (val) => setDialogState(() => isExpense = val!),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (title.isNotEmpty && amount > 0) {
                  final nav = Navigator.of(context);
                  await _dbHelper.insertTransaction({
                    'title': title,
                    'amount': amount,
                    'isExpense': isExpense,
                    'date': DateTime.now().toString(),
                  });
                  if (mounted) {
                    nav.pop();
                    _refreshData();
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
