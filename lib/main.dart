import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'config.dart';

void main() {
  runApp(const SahyadriBankApp());
}

class SahyadriBankApp extends StatelessWidget {
  const SahyadriBankApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sahyadri Digital Bank',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF091E3A),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F6F9),
      ),
      home: const BankHomeScreen(),
    );
  }
}

class BankHomeScreen extends StatefulWidget {
  const BankHomeScreen({super.key});

  @override
  State<BankHomeScreen> createState() => _BankHomeScreenState();
}

class _BankHomeScreenState extends State<BankHomeScreen> {
  bool _isDeveloperMode = false;
  int _devTabIndex = 0;
  int _selectedAccountIndex = 0;
  bool _maskAccountNumber = true;
  String _selectedTxnFilter = 'ALL';
  int _governanceSegment = 0; // 0 = DQ Rules, 1 = Compliance Alerts

  int _titleTapCount = 0;
  DateTime? _lastTapTime;

  bool _isLoading = true;
  String? _errorMessage;

  List<dynamic> _accounts = [];
  List<dynamic> _transactions = [];
  List<dynamic> _branches = [];
  List<dynamic> _auditLogs = [];
  List<dynamic> _dqResults = [];
  List<dynamic> _alerts = [];
  Map<String, dynamic> _historyStats = {};

  static const Map<String, Map<String, String>> _customerProfiles = {
    '1001': {
      'name': 'Aarav Deshmukh',
      'tier': 'PRESTIGE CURRENT',
      'upi': 'aarav.deshmukh@sahyadri',
      'cardLast4': '4821',
    },
    '1002': {
      'name': 'Sneha Kulkarni',
      'tier': 'WEALTH SAVINGS',
      'upi': 'sneha.kulkarni@sahyadri',
      'cardLast4': '7390',
    },
    '1003': {
      'name': 'Rohan Patil',
      'tier': 'CORPORATE EDGE',
      'upi': 'rohan.patil@sahyadri',
      'cardLast4': '1954',
    },
    '1004': {
      'name': 'Priya Joshi',
      'tier': 'PLATINUM SALARY',
      'upi': 'priya.joshi@sahyadri',
      'cardLast4': '6042',
    },
    '1005': {
      'name': 'Vikram Shinde',
      'tier': 'BUSINESS PRIME',
      'upi': 'vikram.shinde@sahyadri',
      'cardLast4': '8517',
    },
    '1006': {
      'name': 'Ananya Gokhale',
      'tier': 'PREMIER SAVINGS',
      'upi': 'ananya.gokhale@sahyadri',
      'cardLast4': '3209',
    },
    '1007': {
      'name': 'Siddharth Pawar',
      'tier': 'TREASURY RESERVE',
      'upi': 'siddharth.pawar@sahyadri',
      'cardLast4': '9463',
    },
  };

  static const Map<String, String> _branchNames = {
    '1': 'Pune Main • FC Road',
    '2': 'Mumbai • BKC Flagship',
    '3': 'Chhatrapati Sambhajinagar',
    '4': 'Nashik • College Road',
    '5': 'Nagpur • Civil Lines',
    '6': 'Kolhapur • Rajarampuri',
    '7': 'Beed • Nagar Road',
  };

  @override
  void initState() {
    super.initState();
    _fetchAllData();
  }

  String _formatINR(dynamic value) {
    final num parsed =
        value is num ? value : (double.tryParse(value.toString()) ?? 0.0);
    final isNegative = parsed < 0;
    final parts = parsed.abs().toStringAsFixed(2).split('.');
    String intPart = parts[0];
    final decPart = parts[1];

    if (intPart.length > 3) {
      final last3 = intPart.substring(intPart.length - 3);
      final rawRest = intPart.substring(0, intPart.length - 3);
      final groups = <String>[];
      for (int i = rawRest.length; i > 0; i -= 2) {
        final start = (i - 2) < 0 ? 0 : i - 2;
        groups.insert(0, rawRest.substring(start, i));
      }
      intPart = '${groups.join(',')},$last3';
    }
    return '${isNegative ? '-' : ''}₹$intPart.$decPart';
  }

  Future<List<dynamic>> _getEndpoint(String path) async {
    final uri = Uri.parse('${AppConfig.apiUrl}$path');
    final response = await http.get(uri).timeout(
          const Duration(seconds: 60),
          onTimeout: () => throw TimeoutException(
            'Server wake-up timed out (60s). Pull down to retry.',
          ),
        );

    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode} on $path');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is List) return decoded;
    if (decoded is Map && decoded.containsKey('data')) {
      return decoded['data'] as List<dynamic>;
    }
    return [];
  }

  Future<List<dynamic>> _getEndpointSafe(String path) async {
    try {
      return await _getEndpoint(path);
    } catch (_) {
      return [];
    }
  }

  Future<void> _fetchAllData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final accounts = await _getEndpoint('/accounts');
      final transactions = await _getEndpoint('/transactions');
      final branches = await _getEndpointSafe('/branches');
      final auditLogs = await _getEndpointSafe('/audit');
      final dqResults = await _getEndpointSafe('/dq');
      final alerts = await _getEndpointSafe('/alerts');
      final historyList = await _getEndpointSafe('/history');

      if (!mounted) return;
      setState(() {
        _accounts = accounts;
        _transactions = transactions;
        _branches = branches;
        _auditLogs = auditLogs;
        _dqResults = dqResults;
        _alerts = alerts;
        _historyStats = historyList.isNotEmpty
            ? Map<String, dynamic>.from(historyList.first as Map)
            : {};
        if (_selectedAccountIndex >= _accounts.length) {
          _selectedAccountIndex = 0;
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  void _handleTitleTap() {
    final now = DateTime.now();
    if (_lastTapTime == null ||
        now.difference(_lastTapTime!) > const Duration(seconds: 2)) {
      _titleTapCount = 1;
    } else {
      _titleTapCount++;
    }
    _lastTapTime = now;

    if (_titleTapCount >= 3) {
      _titleTapCount = 0;
      if (_isDeveloperMode) {
        setState(() => _isDeveloperMode = false);
      } else {
        _showDeveloperLoginDialog();
      }
    }
  }

  void _showDeveloperLoginDialog() {
    final userController = TextEditingController();
    final passController = TextEditingController();
    String? dialogError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Row(
            children: [
              Icon(Icons.shield_outlined, color: Color(0xFF091E3A)),
              SizedBox(width: 10),
              Text('Governance & Ops Console', style: TextStyle(fontSize: 17)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: userController,
                decoration: const InputDecoration(
                  labelText: 'Operator ID',
                  prefixIcon: Icon(Icons.badge_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Security Key',
                  prefixIcon: Icon(Icons.lock_outline),
                  border: OutlineInputBorder(),
                ),
              ),
              if (dialogError != null) ...[
                const SizedBox(height: 10),
                Text(
                  dialogError!,
                  style: const TextStyle(color: Colors.red, fontSize: 13),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF091E3A),
              ),
              onPressed: () {
                if (userController.text.trim() == AppConfig.devUser &&
                    passController.text.trim() == AppConfig.devPass) {
                  Navigator.pop(ctx);
                  setState(() {
                    _isDeveloperMode = true;
                    _devTabIndex = 0;
                  });
                } else {
                  setDialogState(() {
                    dialogError = 'Invalid operator credentials';
                  });
                }
              },
              child: const Text('Unlock Console'),
            ),
          ],
        ),
      ),
    );
  }

  Color _envBadgeColor() {
    switch (AppConfig.appEnv.toUpperCase()) {
      case 'PROD':
        return const Color(0xFFD32F2F);
      case 'TEST':
        return const Color(0xFFF57C00);
      default:
        return const Color(0xFF2E7D32);
    }
  }

  @override
  Widget build(BuildContext context) {
    final openAlertsCount = _alerts
        .where((a) => (a['status'] ?? '').toString().toUpperCase() == 'NEW')
        .length;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF091E3A),
        foregroundColor: Colors.white,
        elevation: 0,
        title: GestureDetector(
          onTap: _handleTitleTap,
          behavior: HitTestBehavior.opaque,
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFD54F), Color(0xFFFFB300)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.account_balance_rounded,
                  color: Color(0xFF091E3A),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sahyadri Digital Bank',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        letterSpacing: 0.2,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Wealth & Treasury Banking',
                      style: TextStyle(fontSize: 11, color: Colors.white60),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (_isDeveloperMode) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: _envBadgeColor(),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white24),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_done, size: 12, color: Colors.white),
                  const SizedBox(width: 4),
                  Text(
                    AppConfig.appEnv.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.logout_rounded, color: Colors.white),
              tooltip: 'Exit Governance Console',
              onPressed: () => setState(() => _isDeveloperMode = false),
            ),
          ] else
            IconButton(
              icon: const Icon(Icons.admin_panel_settings_outlined,
                  color: Colors.white70),
              tooltip: 'Governance Console',
              onPressed: _showDeveloperLoginDialog,
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchAllData,
        child: _isDeveloperMode ? _buildDeveloperView() : _buildCustomerView(),
      ),
      bottomNavigationBar: _isDeveloperMode
          ? NavigationBar(
              backgroundColor: Colors.white,
              elevation: 4,
              selectedIndex: _devTabIndex,
              onDestinationSelected: (idx) =>
                  setState(() => _devTabIndex = idx),
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.storage_outlined),
                  selectedIcon: Icon(Icons.storage),
                  label: 'Warehouse',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.hub_outlined),
                  selectedIcon: Icon(Icons.hub),
                  label: 'Branches',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: openAlertsCount > 0,
                    label: Text('$openAlertsCount'),
                    child: const Icon(Icons.gpp_maybe_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: openAlertsCount > 0,
                    label: Text('$openAlertsCount'),
                    child: const Icon(Icons.gpp_maybe),
                  ),
                  label: 'DQ & Alerts',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.fact_check_outlined),
                  selectedIcon: Icon(Icons.fact_check),
                  label: 'ETL Audit',
                ),
              ],
            )
          : null,
    );
  }

  Widget _buildScrollableMessage(String message, {bool isError = false}) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        SizedBox(
          height: MediaQuery.of(context).size.height * 0.65,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isError ? Icons.cloud_off_rounded : Icons.inbox_outlined,
                  size: 52,
                  color: isError ? Colors.redAccent : Colors.blueGrey,
                ),
                const SizedBox(height: 16),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    color: isError ? Colors.red.shade900 : Colors.black87,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF091E3A),
                  ),
                  onPressed: _fetchAllData,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Sync Now'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ==================== CUSTOMER NEO-BANK VIEW ====================
  Widget _buildCustomerView() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) {
      return _buildScrollableMessage(
        'Unable to reach Core Banking Server.\nPull down to refresh.',
        isError: true,
      );
    }
    if (_accounts.isEmpty) {
      return _buildScrollableMessage('No active accounts found.');
    }

    final selectedAccount = _accounts[_selectedAccountIndex];
    final selectedId = selectedAccount['account_id'].toString();
    final profile = _customerProfiles[selectedId] ??
        {
          'name': 'Account Holder #$selectedId',
          'tier': 'PRIVILEGE BANKING',
          'upi': 'user$selectedId@sahyadri',
          'cardLast4': selectedId.padLeft(4, '0'),
        };

    final double credits =
        double.tryParse((selectedAccount['total_credits'] ?? 0).toString()) ?? 0;
    final double debits =
        double.tryParse((selectedAccount['total_debits'] ?? 0).toString()) ?? 0;
    final double totalFlow = (credits + debits) == 0 ? 1 : (credits + debits);
    final double creditRatio = (credits / totalFlow).clamp(0.05, 0.95);

    final accountTxns = _transactions.where((t) {
      final tid = (t['account_id'] ?? '').toString();
      final matchesAccount = tid.isEmpty || tid == selectedId;
      if (!matchesAccount) return false;
      if (_selectedTxnFilter == 'ALL') return true;
      final type = (t['transaction_type'] ?? t['txn_type'] ?? '')
          .toString()
          .toUpperCase();
      return type == _selectedTxnFilter;
    }).toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        // Top Navy Virtual Card Carousel
        Container(
          decoration: const BoxDecoration(
            color: Color(0xFF091E3A),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(28),
              bottomRight: Radius.circular(28),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(0, 6, 0, 22),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Welcome, ${profile['name']}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Row(
                      children: [
                        InkWell(
                          onTap: () => setState(
                              () => _maskAccountNumber = !_maskAccountNumber),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              _maskAccountNumber
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: Colors.white70,
                              size: 18,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${_selectedAccountIndex + 1}/${_accounts.length}',
                          style: const TextStyle(
                              color: Colors.white54, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 192,
                child: PageView.builder(
                  controller: PageController(viewportFraction: 0.90),
                  itemCount: _accounts.length,
                  onPageChanged: (idx) =>
                      setState(() => _selectedAccountIndex = idx),
                  itemBuilder: (_, idx) {
                    final acc = _accounts[idx];
                    final id = acc['account_id'].toString();
                    final cardProf = _customerProfiles[id] ?? profile;
                    final balance = _formatINR(acc['net_balance'] ?? 0);
                    final maskedAc = _maskAccountNumber
                        ? '•••• •••• $id'
                        : '5010 0089 $id';

                    return Container(
                      margin: const EdgeInsets.only(right: 12),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF1A3A63),
                            Color(0xFF0E2542),
                            Color(0xFF071529),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: const Color(0xFFFFD54F).withOpacity(0.35)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color:
                                      const Color(0xFFFFD54F).withOpacity(0.16),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  cardProf['tier']!,
                                  style: const TextStyle(
                                    color: Color(0xFFFFD54F),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                              const Icon(Icons.contactless_outlined,
                                  color: Colors.white60, size: 22),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Available Liquidity',
                                style: TextStyle(
                                    color: Colors.white60, fontSize: 11),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                balance,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 27,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    maskedAc,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      letterSpacing: 1.1,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'UPI: ${cardProf['upi']}',
                                    style: const TextStyle(
                                        color: Colors.white54, fontSize: 10),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white10,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'VISA ••${cardProf['cardLast4']}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),

        // Quick Banking Action Pills
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _quickAction(Icons.send_rounded, 'NEFT/IMPS'),
                _quickAction(Icons.qr_code_scanner_rounded, 'UPI Pay'),
                _quickAction(Icons.description_outlined, 'e-Statement'),
                _quickAction(Icons.pie_chart_outline_rounded, 'Analytics'),
              ],
            ),
          ),
        ),

        // Cashflow Inflow vs Outflow Ratio Card
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Cashflow Summary',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF091E3A),
                      ),
                    ),
                    Text(
                      '${selectedAccount['total_transactions'] ?? 0} settled txns',
                      style:
                          const TextStyle(fontSize: 11, color: Colors.blueGrey),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    height: 8,
                    child: Row(
                      children: [
                        Expanded(
                          flex: (creditRatio * 100).round(),
                          child: Container(color: const Color(0xFF2E7D32)),
                        ),
                        Expanded(
                          flex: ((1 - creditRatio) * 100).round(),
                          child: Container(color: const Color(0xFFD32F2F)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _cashflowLeg(
                      'Deposits (Inflow)',
                      _formatINR(credits),
                      const Color(0xFF2E7D32),
                    ),
                    _cashflowLeg(
                      'Outflows (Debit)',
                      _formatINR(debits),
                      const Color(0xFFD32F2F),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Filterable Transaction Feed Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Ledger Activity • A/C $selectedId',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF091E3A),
                ),
              ),
              Text(
                '${accountTxns.length} items',
                style: const TextStyle(fontSize: 12, color: Colors.blueGrey),
              ),
            ],
          ),
        ),

        // Transaction Type Filter Chips (Matches Rule R5 Domain)
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: ['ALL', 'DEPOSIT', 'UPI', 'TRANSFER', 'WITHDRAWAL']
                .map((filter) {
              final selected = _selectedTxnFilter == filter;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(
                    filter == 'ALL' ? 'All' : filter,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : const Color(0xFF091E3A),
                    ),
                  ),
                  selected: selected,
                  selectedColor: const Color(0xFF091E3A),
                  backgroundColor: Colors.white,
                  onSelected: (_) =>
                      setState(() => _selectedTxnFilter = filter),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),

        if (accountTxns.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text(
                'No transactions match this filter.',
                style: TextStyle(color: Colors.blueGrey),
              ),
            ),
          )
        else
          ...accountTxns.take(30).map((txn) {
            final rawType = (txn['transaction_type'] ?? txn['txn_type'] ?? '')
                .toString()
                .toUpperCase();
            final isCredit =
                rawType == 'DEPOSIT' || rawType == 'CR' || rawType == 'CREDIT';
            final amount = _formatINR(txn['amount'] ?? 0);
            final branchId = (txn['branch_id'] ?? '').toString();
            final branchLabel =
                _branchNames[branchId] ?? 'Branch #$branchId';
            final date =
                (txn['transaction_date'] ?? txn['txn_date'] ?? '').toString();
            final txnId = (txn['transaction_id'] ?? '').toString();

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: ListTile(
                onTap: () => _showTransactionReceipt(txn, branchLabel, isCredit),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                leading: CircleAvatar(
                  radius: 20,
                  backgroundColor: isCredit
                      ? const Color(0xFFE8F5E9)
                      : const Color(0xFFFFEBEE),
                  child: Icon(
                    _iconForTxnType(rawType),
                    color: isCredit
                        ? const Color(0xFF2E7D32)
                        : const Color(0xFFC62828),
                    size: 19,
                  ),
                ),
                title: Text(
                  _labelForTxnType(rawType),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: Color(0xFF1A1C1E),
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    '$date  •  $branchLabel',
                    style:
                        const TextStyle(fontSize: 11, color: Colors.blueGrey),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${isCredit ? '+' : '-'} $amount',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: isCredit
                            ? const Color(0xFF1B5E20)
                            : const Color(0xFFB71C1C),
                      ),
                    ),
                    if (txnId.isNotEmpty)
                      Text(
                        txnId,
                        style: const TextStyle(
                            fontSize: 10, color: Colors.blueGrey),
                      ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  IconData _iconForTxnType(String type) {
    switch (type) {
      case 'DEPOSIT':
      case 'CR':
      case 'CREDIT':
        return Icons.south_west_rounded;
      case 'UPI':
        return Icons.qr_code_2_rounded;
      case 'TRANSFER':
        return Icons.swap_horiz_rounded;
      default:
        return Icons.north_east_rounded;
    }
  }

  String _labelForTxnType(String type) {
    switch (type) {
      case 'DEPOSIT':
        return 'Direct Deposit / Credit';
      case 'UPI':
        return 'UPI Instant Payment';
      case 'TRANSFER':
        return 'NEFT / RTGS Fund Transfer';
      case 'WITHDRAWAL':
        return 'ATM / Branch Cash Withdrawal';
      default:
        return type.isEmpty ? 'Core Ledger Entry' : type;
    }
  }

  void _showTransactionReceipt(
      Map<dynamic, dynamic> txn, String branchLabel, bool isCredit) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 16),
            CircleAvatar(
              radius: 26,
              backgroundColor: isCredit
                  ? const Color(0xFFE8F5E9)
                  : const Color(0xFFFFEBEE),
              child: Icon(
                isCredit ? Icons.check_circle : Icons.receipt_long,
                color: isCredit
                    ? const Color(0xFF2E7D32)
                    : const Color(0xFFC62828),
                size: 28,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _formatINR(txn['amount'] ?? 0),
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Color(0xFF091E3A),
              ),
            ),
            Text(
              'SETTLED • ${txn['transaction_type'] ?? 'LEDGER'}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.teal,
              ),
            ),
            const Divider(height: 28),
            _receiptRow('Transaction ID', '${txn['transaction_id'] ?? 'N/A'}'),
            _receiptRow('Account Number', 'A/C ${txn['account_id'] ?? ''}'),
            _receiptRow('Value Date', '${txn['transaction_date'] ?? ''}'),
            _receiptRow('Originating Branch', branchLabel),
            _receiptRow('Ingestion Source', '${txn['source_file'] ?? 'Core'}'),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _receiptRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 13, color: Colors.blueGrey)),
          Text(value,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF091E3A))),
        ],
      ),
    );
  }

  Widget _quickAction(IconData icon, String label) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$label synced with Aiven PROD Ledger'),
            duration: const Duration(seconds: 1),
          ),
        );
      },
      child: Column(
        children: [
          CircleAvatar(
            radius: 21,
            backgroundColor: const Color(0xFFEAF0F8),
            child: Icon(icon, color: const Color(0xFF091E3A), size: 20),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF091E3A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cashflowLeg(String label, String amount, Color dotColor) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(fontSize: 11, color: Colors.blueGrey)),
            Text(
              amount,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF091E3A),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ==================== 4-TAB GOVERNANCE & OPS CONSOLE ====================
  Widget _buildDeveloperView() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) {
      return _buildScrollableMessage(
        'API Error (${AppConfig.apiUrl}):\n\n$_errorMessage',
        isError: true,
      );
    }

    // TAB 0: HISTORICAL WAREHOUSE & ACCOUNT LEDGER
    if (_devTabIndex == 0) {
      double totalLiquidity = 0;
      for (final a in _accounts) {
        totalLiquidity +=
            double.tryParse((a['net_balance'] ?? 0).toString()) ?? 0;
      }
      final histCount = _historyStats['total_records'] ?? _transactions.length;
      final lastSync = (_historyStats['last_warehouse_sync'] ?? 'Live')
          .toString()
          .replaceAll('T', ' ');

      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(14),
        children: [
          _kpiBanner(
            title: 'Warehouse Liquidity (${_accounts.length} Accounts)',
            primaryValue: _formatINR(totalLiquidity),
            subtitle: '$histCount Upserted Rows in transactions_hist • $lastSync',
            icon: Icons.storage_rounded,
          ),
          const SizedBox(height: 12),
          ..._accounts.map((acc) {
            final id = acc['account_id'].toString();
            final holder = _customerProfiles[id]?['name'] ?? 'Account #$id';
            return Card(
              elevation: 0,
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'A/C $id  •  $holder',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: Color(0xFF091E3A),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF0F8),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${acc['total_transactions']} txns',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF091E3A),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _metricCol('Net Balance',
                            _formatINR(acc['net_balance'] ?? 0), Colors.black87),
                        _metricCol(
                            'Deposits',
                            _formatINR(acc['total_credits'] ?? 0),
                            const Color(0xFF1B5E20)),
                        _metricCol(
                            'Outflows',
                            _formatINR(acc['total_debits'] ?? 0),
                            const Color(0xFFB71C1C)),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      );
    }

    // TAB 1: BRANCH CLEARING
    if (_devTabIndex == 1) {
      if (_branches.isEmpty) {
        return _buildScrollableMessage('No branch daily summaries found.');
      }
      double totalBranchVol = 0;
      for (final b in _branches) {
        totalBranchVol +=
            double.tryParse((b['total_volume'] ?? 0).toString()) ?? 0;
      }

      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(14),
        children: [
          _kpiBanner(
            title: 'Regional Branch Clearing Volume',
            primaryValue: _formatINR(totalBranchVol),
            subtitle: 'Across ${_branches.length} Daily Branch Batches',
            icon: Icons.hub_rounded,
          ),
          const SizedBox(height: 12),
          ..._branches.map((b) {
            final bId = (b['branch_id'] ?? '').toString();
            final bName = _branchNames[bId] ?? 'Regional Branch #$bId';
            return Card(
              elevation: 0,
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'BR-$bId  •  $bName',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: Color(0xFF091E3A),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${b['transaction_date'] ?? ''}',
                          style: const TextStyle(
                              fontSize: 11, color: Colors.blueGrey),
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _metricCol(
                            'Gross Volume',
                            _formatINR(b['total_volume'] ?? 0),
                            const Color(0xFF091E3A)),
                        _metricCol(
                            'Deposits',
                            _formatINR(b['total_credit'] ?? 0),
                            const Color(0xFF1B5E20)),
                        _metricCol('Txns', '${b['transaction_count'] ?? 0}',
                            Colors.black87),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      );
    }

    // TAB 2: DATA QUALITY (R0-R6) & COMPLIANCE ALERTS (A1-A2)
    if (_devTabIndex == 2) {
      final passedRules = _dqResults
          .where((r) =>
              (r['status'] ?? '').toString().toUpperCase() == 'PASS' ||
              (r['offending_rows'] ?? 0) == 0)
          .length;

      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(14),
        children: [
          _kpiBanner(
            title: 'Data Governance & AML Engine',
            primaryValue: '$passedRules/${_dqResults.length} DQ Rules Passed',
            subtitle: '${_alerts.length} Compliance Alerts Flagged (A1 / A2)',
            icon: Icons.gpp_good_rounded,
          ),
          const SizedBox(height: 12),
          SegmentedButton<int>(
            segments: [
              ButtonSegment(
                value: 0,
                icon: const Icon(Icons.rule_folder_outlined, size: 18),
                label: Text('DQ Rules (${_dqResults.length})'),
              ),
              ButtonSegment(
                value: 1,
                icon: const Icon(Icons.notifications_active_outlined, size: 18),
                label: Text('AML Alerts (${_alerts.length})'),
              ),
            ],
            selected: {_governanceSegment},
            onSelectionChanged: (sel) =>
                setState(() => _governanceSegment = sel.first),
          ),
          const SizedBox(height: 12),
          if (_governanceSegment == 0) ...[
            if (_dqResults.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('No DQ rule runs recorded yet.')),
              )
            else
              ..._dqResults.map((dq) {
                final ruleId = (dq['rule_id'] ?? '').toString();
                final severity =
                    (dq['severity'] ?? 'ERROR').toString().toUpperCase();
                final status =
                    (dq['status'] ?? 'PASS').toString().toUpperCase();
                final offending = dq['offending_rows'] ?? 0;
                final isPass = status == 'PASS' && offending == 0;

                return Card(
                  elevation: 0,
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isPass
                          ? const Color(0xFFE8F5E9)
                          : const Color(0xFFFFEBEE),
                      child: Text(
                        ruleId,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: isPass
                              ? const Color(0xFF1B5E20)
                              : const Color(0xFFB71C1C),
                        ),
                      ),
                    ),
                    title: Text(
                      (dq['description'] ?? '').toString(),
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Severity: $severity  •  Offending Rows: $offending',
                      style:
                          const TextStyle(fontSize: 11, color: Colors.blueGrey),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isPass
                            ? const Color(0xFFE8F5E9)
                            : const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isPass
                              ? const Color(0xFF1B5E20)
                              : const Color(0xFFB71C1C),
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ] else ...[
            if (_alerts.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('No AML / velocity alerts triggered.')),
              )
            else
              ..._alerts.map((al) {
                final ruleId = (al['rule_id'] ?? 'A1').toString();
                final isHighValue = ruleId == 'A1';
                return Card(
                  elevation: 0,
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isHighValue
                          ? const Color(0xFFFFEBEE)
                          : const Color(0xFFFFF3E0),
                      child: Icon(
                        isHighValue
                            ? Icons.warning_amber_rounded
                            : Icons.speed_rounded,
                        color: isHighValue
                            ? const Color(0xFFC62828)
                            : const Color(0xFFEF6C00),
                        size: 20,
                      ),
                    ),
                    title: Text(
                      '[$ruleId] A/C ${al['account_id']} • ${al['detail']}',
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Alert Date: ${al['alert_date']}  •  Status: ${al['status']}',
                      style:
                          const TextStyle(fontSize: 11, color: Colors.blueGrey),
                    ),
                  ),
                );
              }),
          ],
        ],
      );
    }

    // TAB 3: MULTI-FORMAT ETL AUDIT
    if (_auditLogs.isEmpty) {
      return _buildScrollableMessage('No ETL audit logs found.');
    }
    int totalRowsLoaded = 0;
    int successCount = 0;
    for (final log in _auditLogs) {
      totalRowsLoaded +=
          int.tryParse((log['rows_loaded'] ?? 0).toString()) ?? 0;
      if ((log['status'] ?? '').toString().toUpperCase() == 'SUCCESS') {
        successCount++;
      }
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(14),
      children: [
        _kpiBanner(
          title: 'Multi-Format Ingestion Pipeline',
          primaryValue: '$totalRowsLoaded Rows Ingested',
          subtitle: '$successCount / ${_auditLogs.length} Staging Loads Verified',
          icon: Icons.fact_check_rounded,
        ),
        const SizedBox(height: 12),
        ..._auditLogs.map((log) {
          final status = (log['status'] ?? 'UNKNOWN').toString().toUpperCase();
          final isSuccess = status == 'SUCCESS';
          final fileName = (log['source_file'] ?? 'Batch File').toString();
          final targetTable = (log['target_table'] ?? '').toString();
          final rowsRead = log['rows_read'] ?? 0;
          final rowsLoaded = log['rows_loaded'] ?? 0;
          final runTs = (log['run_ts'] ?? '').toString().replaceAll('T', ' ');

          return Card(
            elevation: 0,
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 10),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isSuccess ? Icons.check_circle : Icons.error,
                        color: isSuccess
                            ? const Color(0xFF2E7D32)
                            : const Color(0xFFC62828),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          fileName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: Color(0xFF091E3A),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isSuccess
                              ? const Color(0xFFE8F5E9)
                              : const Color(0xFFFFEBEE),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isSuccess
                                ? const Color(0xFF1B5E20)
                                : const Color(0xFFB71C1C),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _metricCol('Target Table', targetTable, Colors.black87),
                      _metricCol('Read / Loaded', '$rowsRead / $rowsLoaded',
                          const Color(0xFF091E3A)),
                      _metricCol('Audit ID', '#${log['audit_id'] ?? '-'}',
                          Colors.blueGrey),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Executed: $runTs  •  ${log['message'] ?? 'Verified'}',
                    style:
                        const TextStyle(fontSize: 11, color: Colors.blueGrey),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _kpiBanner({
    required String title,
    required String primaryValue,
    required String subtitle,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF091E3A), Color(0xFF163A63)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Colors.white.withOpacity(0.14),
            child: Icon(icon, color: const Color(0xFFFFD54F), size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 3),
                Text(
                  primaryValue,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: const TextStyle(
                        color: Colors.tealAccent, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricCol(String label, String value, Color valueColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 11, color: Colors.blueGrey)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}