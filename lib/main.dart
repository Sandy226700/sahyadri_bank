import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'config.dart';

typedef AccountRecord = Map<dynamic, dynamic>;

enum UserRole { none, banker, developer }

void main() {
  runApp(const SahyadriBankApp());
}

class SahyadriBankApp extends StatelessWidget {
  const SahyadriBankApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SDB',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF091E3A),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF3F6FA),
      ),
      home: const PortalAuthRouter(),
    );
  }
}

// ==================== MASTER BANKING DIRECTORY METADATA ====================
class BranchMeta {
  final String branchId;
  final String branchCode;
  final String branchName;
  final String city;
  final String ifsc;

  const BranchMeta({
    required this.branchId,
    required this.branchCode,
    required this.branchName,
    required this.city,
    required this.ifsc,
  });
}

const List<BranchMeta> kBranchDirectory = [
  BranchMeta(
    branchId: '1',
    branchCode: 'PUN-01',
    branchName: 'FC Road Flagship Branch',
    city: 'Pune',
    ifsc: 'SAHY0000101',
  ),
  BranchMeta(
    branchId: '8',
    branchCode: 'PUN-02',
    branchName: 'Hinjawadi IT Park Branch',
    city: 'Pune',
    ifsc: 'SAHY0000102',
  ),
  BranchMeta(
    branchId: '2',
    branchCode: 'MUM-01',
    branchName: 'BKC Corporate Treasury',
    city: 'Mumbai',
    ifsc: 'SAHY0000201',
  ),
  BranchMeta(
    branchId: '9',
    branchCode: 'MUM-02',
    branchName: 'Nariman Point Main',
    city: 'Mumbai',
    ifsc: 'SAHY0000202',
  ),
  BranchMeta(
    branchId: '3',
    branchCode: 'CSN-01',
    branchName: 'Jalna Road Regional Hub',
    city: 'Chhatrapati Sambhajinagar',
    ifsc: 'SAHY0000301',
  ),
  BranchMeta(
    branchId: '4',
    branchCode: 'NSK-01',
    branchName: 'College Road Branch',
    city: 'Nashik',
    ifsc: 'SAHY0000401',
  ),
  BranchMeta(
    branchId: '5',
    branchCode: 'NGP-01',
    branchName: 'Civil Lines Main Branch',
    city: 'Nagpur',
    ifsc: 'SAHY0000501',
  ),
  BranchMeta(
    branchId: '6',
    branchCode: 'KOP-01',
    branchName: 'Rajarampuri Branch',
    city: 'Kolhapur',
    ifsc: 'SAHY0000601',
  ),
  BranchMeta(
    branchId: '7',
    branchCode: 'BED-01',
    branchName: 'Nagar Road District Branch',
    city: 'Beed',
    ifsc: 'SAHY0000701',
  ),
];

const Map<String, Map<String, String>> kCustomerDirectory = {
  '1001': {
    'name': 'Aarav Deshmukh',
    'tier': 'PRESTIGE CURRENT',
    'upi': 'aarav.deshmukh@sahyadri',
    'phone': '+91 98220 41001',
    'branchId': '1',
  },
  '1002': {
    'name': 'Sneha Kulkarni',
    'tier': 'WEALTH SAVINGS',
    'upi': 'sneha.kulkarni@sahyadri',
    'phone': '+91 98220 41002',
    'branchId': '2',
  },
  '1003': {
    'name': 'Rohan Patil',
    'tier': 'CORPORATE EDGE',
    'upi': 'rohan.patil@sahyadri',
    'phone': '+91 98220 41003',
    'branchId': '3',
  },
  '1004': {
    'name': 'Priya Joshi',
    'tier': 'PLATINUM SALARY',
    'upi': 'priya.joshi@sahyadri',
    'phone': '+91 98220 41004',
    'branchId': '4',
  },
  '1005': {
    'name': 'Vikram Shinde',
    'tier': 'BUSINESS PRIME',
    'upi': 'vikram.shinde@sahyadri',
    'phone': '+91 98220 41005',
    'branchId': '5',
  },
  '1006': {
    'name': 'Ananya Gokhale',
    'tier': 'PREMIER SAVINGS',
    'upi': 'ananya.gokhale@sahyadri',
    'phone': '+91 98220 41006',
    'branchId': '6',
  },
  '1007': {
    'name': 'Siddharth Pawar',
    'tier': 'TREASURY RESERVE',
    'upi': 'siddharth.pawar@sahyadri',
    'phone': '+91 98220 41007',
    'branchId': '7',
  },
  '1008': {
    'name': 'Meera Chavan',
    'tier': 'WEALTH SAVINGS',
    'upi': 'meera.chavan@sahyadri',
    'phone': '+91 98220 41008',
    'branchId': '8',
  },
  '1009': {
    'name': 'Aditya Bhosale',
    'tier': 'CORPORATE CURRENT',
    'upi': 'aditya.bhosale@sahyadri',
    'phone': '+91 98220 41009',
    'branchId': '9',
  },
  '1010': {
    'name': 'Kavita Jadhav',
    'tier': 'PRIVILEGE SAVINGS',
    'upi': 'kavita.jadhav@sahyadri',
    'phone': '+91 98220 41010',
    'branchId': '1',
  },
};

String formatINR(dynamic value) {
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

Future<void> exportCsvFile({
  required BuildContext context,
  required String fileName,
  required List<List<dynamic>> rows,
  String? headerBanner,
}) async {
  try {
    final buffer = StringBuffer();
    if (headerBanner != null && headerBanner.isNotEmpty) {
      buffer.writeln(headerBanner);
      buffer.writeln('');
    }
    for (final row in rows) {
      final escaped = row.map((cell) {
        final s = (cell ?? '').toString().replaceAll('"', '""');
        return '"$s"';
      }).join(',');
      buffer.writeln(escaped);
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsString(buffer.toString(), flush: true);

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'text/csv')],
      subject: 'Sahyadri Digital Bank • $fileName',
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Export failed: $e')),
    );
  }
}

// ==================== ROLE ROUTER ====================
class PortalAuthRouter extends StatefulWidget {
  const PortalAuthRouter({super.key});

  @override
  State<PortalAuthRouter> createState() => _PortalAuthRouterState();
}

class _PortalAuthRouterState extends State<PortalAuthRouter> {
  UserRole _activeRole = UserRole.none;
  String _loggedInUser = '';

  void _handleSignOut() {
    setState(() {
      _activeRole = UserRole.none;
      _loggedInUser = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_activeRole == UserRole.banker) {
      return BankerWorkspaceScreen(
        bankerId: _loggedInUser,
        onLogout: _handleSignOut,
      );
    }

    if (_activeRole == UserRole.developer) {
      return DeveloperConsoleScreen(
        developerId: _loggedInUser,
        onLogout: _handleSignOut,
      );
    }

    return DualRoleLoginScreen(
      onAuthenticated: (role, username) {
        setState(() {
          _activeRole = role;
          _loggedInUser = username;
        });
      },
    );
  }
}

// ==================== DUAL-ROLE AUTHENTICATION GATE ====================
class DualRoleLoginScreen extends StatefulWidget {
  final void Function(UserRole role, String username) onAuthenticated;
  const DualRoleLoginScreen({super.key, required this.onAuthenticated});

  @override
  State<DualRoleLoginScreen> createState() => _DualRoleLoginScreenState();
}

class _DualRoleLoginScreenState extends State<DualRoleLoginScreen> {
  UserRole _selectedPortal = UserRole.banker;
  final _userController = TextEditingController();
  final _passController = TextEditingController();
  bool _obscurePassword = true;
  String? _errorText;

  void _attemptLogin() {
    final user = _userController.text.trim();
    final pass = _passController.text.trim();

    if (_selectedPortal == UserRole.banker) {
      if (user == AppConfig.bankerUser && pass == AppConfig.bankerPass) {
        setState(() => _errorText = null);
        widget.onAuthenticated(UserRole.banker, user);
      } else {
        setState(() {
          _errorText = 'Invalid Banker ID or Password for Branch Portal';
        });
      }
    } else {
      if (user == AppConfig.devUser && pass == AppConfig.devPass) {
        setState(() => _errorText = null);
        widget.onAuthenticated(UserRole.developer, user);
      } else {
        setState(() {
          _errorText = 'Invalid Developer ID or Key for Data Ops Console';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBanker = _selectedPortal == UserRole.banker;
    final accentColor =
        isBanker ? const Color(0xFFFFD54F) : const Color(0xFF4DD0E1);

    return Scaffold(
      backgroundColor: const Color(0xFF091E3A),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isBanker
                          ? [const Color(0xFFFFD54F), const Color(0xFFFFB300)]
                          : [const Color(0xFF4DD0E1), const Color(0xFF0097A7)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(
                    isBanker
                        ? Icons.account_balance_rounded
                        : Icons.terminal_rounded,
                    color: const Color(0xFF091E3A),
                    size: 36,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Sahyadri Digital Bank',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${isBanker ? 'BRANCH BANKING PORTAL' : 'DATA PIPELINE & OPS CONSOLE'} • ${AppConfig.appEnv.toUpperCase()}',
                  style: TextStyle(
                    color: accentColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _roleTabButton(
                          label: 'Banker Portal',
                          icon: Icons.business_center_outlined,
                          selected: isBanker,
                          onTap: () => setState(() {
                            _selectedPortal = UserRole.banker;
                            _errorText = null;
                          }),
                        ),
                      ),
                      Expanded(
                        child: _roleTabButton(
                          label: 'Developer Ops',
                          icon: Icons.code_rounded,
                          selected: !isBanker,
                          onTap: () => setState(() {
                            _selectedPortal = UserRole.developer;
                            _errorText = null;
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isBanker
                            ? 'Banker Sign In'
                            : 'Developer / Data Ops Sign In',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF091E3A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isBanker
                            ? 'Access customer accounts, branches & e-Statements'
                            : 'Access ETL execution logs, DQ rules & warehouse telemetry',
                        style: const TextStyle(
                            fontSize: 12, color: Colors.blueGrey),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: _userController,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText:
                              isBanker ? 'Banker Employee ID' : 'Developer ID',
                          prefixIcon: Icon(isBanker
                              ? Icons.badge_outlined
                              : Icons.admin_panel_settings_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _passController,
                        obscureText: _obscurePassword,
                        onSubmitted: (_) => _attemptLogin(),
                        decoration: InputDecoration(
                          labelText:
                              isBanker ? 'Banker Password' : 'Ops Access Key',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(_obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined),
                            onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      if (_errorText != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFEBEE),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _errorText!,
                            style: const TextStyle(
                              color: Color(0xFFC62828),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF091E3A),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _attemptLogin,
                        icon: const Icon(Icons.login_rounded),
                        label: Text(
                          isBanker
                              ? 'Open Customer & Branch Portal'
                              : 'Open Data Engineering Console',
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _roleTabButton({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: selected ? const Color(0xFF091E3A) : Colors.white70,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? const Color(0xFF091E3A) : Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// PORTAL A: BANKER PORTAL (CUSTOMER DATA ONLY)
// ============================================================================
class BankerWorkspaceScreen extends StatefulWidget {
  final String bankerId;
  final VoidCallback onLogout;

  const BankerWorkspaceScreen({
    super.key,
    required this.bankerId,
    required this.onLogout,
  });

  @override
  State<BankerWorkspaceScreen> createState() => _BankerWorkspaceScreenState();
}

class _BankerWorkspaceScreenState extends State<BankerWorkspaceScreen> {
  String _citySearchQuery = '';
  final _searchController = TextEditingController();

  bool _isLoading = true;
  String? _errorMessage;
  List<dynamic> _accounts = [];

  @override
  void initState() {
    super.initState();
    _loadCustomerDirectory();
  }

  Future<void> _loadCustomerDirectory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final uri = Uri.parse('${AppConfig.apiUrl}/accounts');
      final response = await http.get(uri).timeout(
            const Duration(seconds: 60),
            onTimeout: () =>
                throw TimeoutException('Server wake-up timed out (60s).'),
          );
      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode} on /accounts');
      }
      final decoded = jsonDecode(response.body);
      if (!mounted) return;
      setState(() {
        _accounts = decoded is List ? decoded : [];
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

  String _resolveBranchIdForAccount(AccountRecord acc) {
    final id = acc['account_id'].toString();
    if (kCustomerDirectory.containsKey(id)) {
      return kCustomerDirectory[id]!['branchId']!;
    }
    final backendBranch = (acc['branch_id'] ?? '').toString();
    if (backendBranch.isNotEmpty) return backendBranch;
    return '1';
  }

  List<AccountRecord> _accountsForBranch(String branchId) {
    return _accounts
        .where((a) => _resolveBranchIdForAccount(a as AccountRecord) == branchId)
        .map((a) => AccountRecord.from(a as Map))
        .toList();
  }

  List<AccountRecord> _accountsForCity(String city) {
    final cityBranchIds = kBranchDirectory
        .where((b) => b.city.toLowerCase() == city.toLowerCase())
        .map((b) => b.branchId)
        .toSet();
    return _accounts
        .where((a) => cityBranchIds
            .contains(_resolveBranchIdForAccount(a as AccountRecord)))
        .map((a) => AccountRecord.from(a as Map))
        .toList();
  }

  void _openDirectAccountLookup(String query) {
    final q = query.trim().toLowerCase();
    final matches = _accounts.where((a) {
      final id = a['account_id'].toString().toLowerCase();
      final name =
          (kCustomerDirectory[a['account_id'].toString()]?['name'] ?? '')
              .toLowerCase();
      return id.contains(q) || name.contains(q);
    }).toList();

    if (matches.length == 1) {
      final acc = AccountRecord.from(matches.first as Map);
      final bId = _resolveBranchIdForAccount(acc);
      final branch = kBranchDirectory.firstWhere(
        (b) => b.branchId == bId,
        orElse: () => kBranchDirectory.first,
      );
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CustomerLedgerScreen(
            account: acc,
            branch: branch,
          ),
        ),
      );
    }
  }

  void _exportRegionalNetworkCsv() {
    final rows = <List<dynamic>>[
      [
        'City',
        'Branch Code',
        'Branch Name',
        'IFSC',
        'Registered Customers',
        'Total Deposits (INR)'
      ]
    ];
    for (final b in kBranchDirectory) {
      final bAccs = _accountsForBranch(b.branchId);
      double bal = 0;
      for (final a in bAccs) {
        bal += double.tryParse((a['net_balance'] ?? 0).toString()) ?? 0;
      }
      rows.add([
        b.city,
        b.branchCode,
        b.branchName,
        b.ifsc,
        bAccs.length,
        bal.toStringAsFixed(2),
      ]);
    }
    exportCsvFile(
      context: context,
      fileName: 'Sahyadri_Bank_Cities_Branches.csv',
      headerBanner: 'SAHYADRI DIGITAL BANK - REGIONAL CITY & BRANCH DIRECTORY',
      rows: rows,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF091E3A),
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sahyadri Digital Bank',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              'Banker Portal • Officer: ${widget.bankerId}',
              style: const TextStyle(fontSize: 11, color: Color(0xFFFFD54F)),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share_rounded),
            tooltip: 'Export Cities & Branches CSV',
            onPressed: _exportRegionalNetworkCsv,
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Sign Out',
            onPressed: widget.onLogout,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadCustomerDirectory,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
                ? _buildErrorView()
                : _buildCitiesLayer(),
      ),
    );
  }

  Widget _buildErrorView() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        SizedBox(
          height: MediaQuery.of(context).size.height * 0.6,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off, size: 48, color: Colors.redAccent),
                const SizedBox(height: 12),
                Text('Connection Error: $_errorMessage',
                    textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _loadCustomerDirectory,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry Connection'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCitiesLayer() {
    final allCities = kBranchDirectory.map((b) => b.city).toSet().toList();
    final q = _citySearchQuery.trim().toLowerCase();

    final List<AccountRecord> matchingAccounts = q.isEmpty
        ? <AccountRecord>[]
        : _accounts
            .where((a) {
              final id = a['account_id'].toString().toLowerCase();
              final name = (kCustomerDirectory[a['account_id'].toString()]
                          ?['name'] ??
                      '')
                  .toLowerCase();
              return id.contains(q) || name.contains(q);
            })
            .map((a) => AccountRecord.from(a as Map))
            .toList();

    final filteredCities = allCities.where((city) {
      if (q.isEmpty) return true;
      if (city.toLowerCase().contains(q)) return true;
      return kBranchDirectory.any((b) =>
          b.city == city &&
          (b.branchName.toLowerCase().contains(q) ||
              b.branchCode.toLowerCase().contains(q)));
    }).toList();

    double totalBankDeposits = 0;
    for (final a in _accounts) {
      totalBankDeposits +=
          double.tryParse((a['net_balance'] ?? 0).toString()) ?? 0;
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Container(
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
              const CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white12,
                child: Icon(Icons.account_balance_rounded,
                    color: Color(0xFFFFD54F), size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Customer Deposits Across Network',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      formatINR(totalBankDeposits),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${allCities.length} Cities  •  ${kBranchDirectory.length} Branches  •  ${_accounts.length} Customers',
                      style: const TextStyle(
                          color: Colors.tealAccent, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _searchController,
          onChanged: (val) => setState(() => _citySearchQuery = val),
          onSubmitted: _openDirectAccountLookup,
          decoration: InputDecoration(
            hintText: 'Search city, branch, or account number (e.g. 1001)...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _citySearchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _citySearchQuery = '');
                    },
                  )
                : null,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        if (matchingAccounts.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            'Direct Account Matches (${matchingAccounts.length})',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF091E3A),
            ),
          ),
          const SizedBox(height: 6),
          ...matchingAccounts.map((acc) {
            final id = acc['account_id'].toString();
            final profile = kCustomerDirectory[id];
            final bId = _resolveBranchIdForAccount(acc);
            final branch = kBranchDirectory.firstWhere(
              (b) => b.branchId == bId,
              orElse: () => kBranchDirectory.first,
            );
            return Card(
              elevation: 0,
              color: const Color(0xFFEAF2FF),
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFF091E3A),
                  child: Icon(Icons.person, color: Color(0xFFFFD54F), size: 18),
                ),
                title: Text(
                  'A/C $id • ${profile?['name'] ?? 'Account Holder'}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: Text(
                  '${branch.city} (${branch.branchCode}) • ${formatINR(acc['net_balance'] ?? 0)}',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: const Icon(Icons.arrow_forward_ios, size: 15),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CustomerLedgerScreen(
                        account: acc,
                        branch: branch,
                      ),
                    ),
                  );
                },
              ),
            );
          }),
        ],
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Select City',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF091E3A),
              ),
            ),
            Text(
              '${filteredCities.length} cities',
              style: const TextStyle(fontSize: 12, color: Colors.blueGrey),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...filteredCities.map((city) {
          final cityBranches =
              kBranchDirectory.where((b) => b.city == city).toList();
          final cityAccounts = _accountsForCity(city);
          double cityBalance = 0;
          for (final a in cityAccounts) {
            cityBalance +=
                double.tryParse((a['net_balance'] ?? 0).toString()) ?? 0;
          }

          return Card(
            elevation: 0,
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 10),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: CircleAvatar(
                radius: 22,
                backgroundColor: const Color(0xFFEAF0F8),
                child: const Icon(Icons.location_city_rounded,
                    color: Color(0xFF091E3A)),
              ),
              title: Text(
                city,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: Color(0xFF091E3A),
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '${cityBranches.length} Branch${cityBranches.length > 1 ? 'es' : ''}  •  ${cityAccounts.length} Registered Customers',
                  style: const TextStyle(fontSize: 12, color: Colors.blueGrey),
                ),
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatINR(cityBalance),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: Color(0xFF1B5E20),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Icon(Icons.chevron_right_rounded,
                      color: Colors.blueGrey),
                ],
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CityBranchesScreen(
                      city: city,
                      branches: cityBranches,
                      allAccounts: _accounts,
                    ),
                  ),
                );
              },
            ),
          );
        }),
      ],
    );
  }
}

// ==================== LAYER 2: BRANCHES UNDER CITY ====================
class CityBranchesScreen extends StatefulWidget {
  final String city;
  final List<BranchMeta> branches;
  final List<dynamic> allAccounts;

  const CityBranchesScreen({
    super.key,
    required this.city,
    required this.branches,
    required this.allAccounts,
  });

  @override
  State<CityBranchesScreen> createState() => _CityBranchesScreenState();
}

class _CityBranchesScreenState extends State<CityBranchesScreen> {
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();

  List<AccountRecord> _accountsInBranch(String branchId) {
    return widget.allAccounts
        .where((a) {
          final id = a['account_id'].toString();
          final mapped = kCustomerDirectory[id]?['branchId'] ??
              (a['branch_id'] ?? '1').toString();
          return mapped == branchId;
        })
        .map((a) => AccountRecord.from(a as Map))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchQuery.trim().toLowerCase();

    final filteredBranches = widget.branches.where((b) {
      if (q.isEmpty) return true;
      return b.branchName.toLowerCase().contains(q) ||
          b.branchCode.toLowerCase().contains(q) ||
          b.ifsc.toLowerCase().contains(q);
    }).toList();

    final cityBranchIds = widget.branches.map((b) => b.branchId).toSet();
    final List<AccountRecord> matchingCityAccounts = q.isEmpty
        ? <AccountRecord>[]
        : widget.allAccounts
            .where((a) {
              final id = a['account_id'].toString();
              final bId = kCustomerDirectory[id]?['branchId'] ??
                  (a['branch_id'] ?? '1').toString();
              if (!cityBranchIds.contains(bId)) return false;
              final name =
                  (kCustomerDirectory[id]?['name'] ?? '').toLowerCase();
              return id.toLowerCase().contains(q) || name.contains(q);
            })
            .map((a) => AccountRecord.from(a as Map))
            .toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF091E3A),
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${widget.city} Branches',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text('${widget.branches.length} Operating Branches',
                style: const TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share_rounded),
            tooltip: 'Export City Branches CSV',
            onPressed: () {
              final rows = <List<dynamic>>[
                [
                  'City',
                  'Branch Code',
                  'Branch Name',
                  'IFSC',
                  'Customers',
                  'Total Deposits (INR)'
                ]
              ];
              for (final b in filteredBranches) {
                final accs = _accountsInBranch(b.branchId);
                double sum = 0;
                for (final a in accs) {
                  sum +=
                      double.tryParse((a['net_balance'] ?? 0).toString()) ?? 0;
                }
                rows.add([
                  widget.city,
                  b.branchCode,
                  b.branchName,
                  b.ifsc,
                  accs.length,
                  sum.toStringAsFixed(2),
                ]);
              }
              exportCsvFile(
                context: context,
                fileName: 'Sahyadri_${widget.city}_Branches.csv',
                headerBanner:
                    'SAHYADRI DIGITAL BANK - ${widget.city.toUpperCase()} BRANCH REPORT',
                rows: rows,
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Search branch name, IFSC, or account number...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          if (matchingCityAccounts.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Matching Customers in ${widget.city} (${matchingCityAccounts.length})',
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF091E3A)),
            ),
            const SizedBox(height: 6),
            ...matchingCityAccounts.map((acc) {
              final id = acc['account_id'].toString();
              final bId = kCustomerDirectory[id]?['branchId'] ??
                  (acc['branch_id'] ?? '1').toString();
              final branch = widget.branches.firstWhere(
                (b) => b.branchId == bId,
                orElse: () => widget.branches.first,
              );
              return Card(
                elevation: 0,
                color: const Color(0xFFEAF2FF),
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.person, color: Color(0xFF091E3A)),
                  title: Text(
                      'A/C $id • ${kCustomerDirectory[id]?['name'] ?? 'Customer'}'),
                  subtitle: Text('${branch.branchName} (${branch.branchCode})'),
                  trailing: Text(formatINR(acc['net_balance'] ?? 0),
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          CustomerLedgerScreen(account: acc, branch: branch),
                    ),
                  ),
                ),
              );
            }),
          ],
          const SizedBox(height: 14),
          ...filteredBranches.map((branch) {
            final branchAccs = _accountsInBranch(branch.branchId);
            double branchLiquidity = 0;
            for (final a in branchAccs) {
              branchLiquidity +=
                  double.tryParse((a['net_balance'] ?? 0).toString()) ?? 0;
            }

            return Card(
              elevation: 0,
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BranchCustomersScreen(
                          branch: branch,
                          customers: branchAccs,
                        ),
                      ),
                    );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF0F8),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${branch.branchCode} • ${branch.ifsc}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF091E3A),
                              ),
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios_rounded,
                              size: 15, color: Colors.blueGrey),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        branch.branchName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF091E3A),
                        ),
                      ),
                      const Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Registered Customers',
                                  style: TextStyle(
                                      fontSize: 11, color: Colors.blueGrey)),
                              Text(
                                '${branchAccs.length} Account Holders',
                                style: const TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('Branch Deposits',
                                  style: TextStyle(
                                      fontSize: 11, color: Colors.blueGrey)),
                              Text(
                                formatINR(branchLiquidity),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1B5E20),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ==================== LAYER 3: CUSTOMERS UNDER BRANCH ====================
class BranchCustomersScreen extends StatefulWidget {
  final BranchMeta branch;
  final List<AccountRecord> customers;

  const BranchCustomersScreen({
    super.key,
    required this.branch,
    required this.customers,
  });

  @override
  State<BranchCustomersScreen> createState() => _BranchCustomersScreenState();
}

class _BranchCustomersScreenState extends State<BranchCustomersScreen> {
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final q = _searchQuery.trim().toLowerCase();
    final filteredCustomers = widget.customers.where((acc) {
      if (q.isEmpty) return true;
      final id = acc['account_id'].toString().toLowerCase();
      final profile = kCustomerDirectory[acc['account_id'].toString()];
      final name = (profile?['name'] ?? '').toLowerCase();
      final tier = (profile?['tier'] ?? '').toLowerCase();
      return id.contains(q) || name.contains(q) || tier.contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF091E3A),
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.branch.branchName,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text('${widget.branch.city} • ${widget.branch.ifsc}',
                style: const TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share_rounded),
            tooltip: 'Export Branch Customers CSV',
            onPressed: () {
              final rows = <List<dynamic>>[
                [
                  'Account ID',
                  'Customer Name',
                  'Account Tier',
                  'Branch',
                  'City',
                  'Total Txns',
                  'Net Balance (INR)'
                ]
              ];
              for (final c in filteredCustomers) {
                final id = c['account_id'].toString();
                final prof = kCustomerDirectory[id];
                rows.add([
                  id,
                  prof?['name'] ?? 'Account Holder #$id',
                  prof?['tier'] ?? 'STANDARD',
                  widget.branch.branchName,
                  widget.branch.city,
                  c['total_transactions'] ?? 0,
                  c['net_balance'] ?? 0,
                ]);
              }
              exportCsvFile(
                context: context,
                fileName: 'Sahyadri_${widget.branch.branchCode}_Customers.csv',
                headerBanner:
                    'SAHYADRI DIGITAL BANK - REGISTERED CUSTOMERS (${widget.branch.branchName})',
                rows: rows,
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Search account holder by name or account number...',
              prefixIcon: const Icon(Icons.person_search_outlined),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Registered Account Holders (${filteredCustomers.length})',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF091E3A),
            ),
          ),
          const SizedBox(height: 8),
          if (filteredCustomers.isEmpty)
            const Card(
              color: Colors.white,
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                    child: Text('No registered customers match your search.')),
              ),
            )
          else
            ...filteredCustomers.map((acc) {
              final id = acc['account_id'].toString();
              final prof = kCustomerDirectory[id];
              final holderName = prof?['name'] ?? 'Account Holder #$id';
              final tier = prof?['tier'] ?? 'PRIVILEGE ACCOUNT';

              return Card(
                elevation: 0,
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    radius: 22,
                    backgroundColor: const Color(0xFF091E3A),
                    child: Text(
                      holderName.substring(0, 1),
                      style: const TextStyle(
                        color: Color(0xFFFFD54F),
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  title: Text(
                    holderName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: Color(0xFF091E3A),
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'A/C: $id  •  $tier\n${acc['total_transactions'] ?? 0} Ledger Entries',
                      style:
                          const TextStyle(fontSize: 12, color: Colors.blueGrey),
                    ),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatINR(acc['net_balance'] ?? 0),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: Color(0xFF1B5E20),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'View Ledger →',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF091E3A),
                        ),
                      ),
                    ],
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CustomerLedgerScreen(
                          account: acc,
                          branch: widget.branch,
                        ),
                      ),
                    );
                  },
                ),
              );
            }),
        ],
      ),
    );
  }
}

// ==================== LAYER 4: FULL CUSTOMER LEDGER & e-STATEMENT ====================
class CustomerLedgerScreen extends StatefulWidget {
  final AccountRecord account;
  final BranchMeta branch;

  const CustomerLedgerScreen({
    super.key,
    required this.account,
    required this.branch,
  });

  @override
  State<CustomerLedgerScreen> createState() => _CustomerLedgerScreenState();
}

class _CustomerLedgerScreenState extends State<CustomerLedgerScreen> {
  bool _isLoadingTxns = true;
  String? _txnError;
  List<dynamic> _allAccountTransactions = [];
  String _searchQuery = '';
  String _typeFilter = 'ALL';
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchFullCustomerLedger();
  }

  Future<void> _fetchFullCustomerLedger() async {
    setState(() {
      _isLoadingTxns = true;
      _txnError = null;
    });

    final accId = widget.account['account_id'].toString();
    try {
      final uri =
          Uri.parse('${AppConfig.apiUrl}/transactions?account_id=$accId');
      final res = await http.get(uri).timeout(const Duration(seconds: 60));
      if (res.statusCode != 200) {
        throw Exception('HTTP ${res.statusCode}');
      }
      final decoded = jsonDecode(res.body);
      if (!mounted) return;
      setState(() {
        _allAccountTransactions = decoded is List ? decoded : [];
        _isLoadingTxns = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _txnError = e.toString();
        _isLoadingTxns = false;
      });
    }
  }

  Future<void> _exportEStatement(List<dynamic> txnsToExport) async {
    final accId = widget.account['account_id'].toString();
    final prof = kCustomerDirectory[accId];
    final holderName = prof?['name'] ?? 'Account Holder #$accId';
    final nowStr = DateTime.now().toIso8601String().substring(0, 19);

    final banner = '''
SAHYADRI DIGITAL BANK - OFFICIAL ELECTRONIC ACCOUNT STATEMENT (e-STATEMENT)
Account Holder: $holderName | Account Number: $accId | Tier: ${prof?['tier'] ?? 'PRIVILEGE'}
Home Branch: ${widget.branch.branchName} (${widget.branch.city}) | IFSC: ${widget.branch.ifsc}
Available Balance: ${formatINR(widget.account['net_balance'] ?? 0)} | Total Credits: ${formatINR(widget.account['total_credits'] ?? 0)} | Total Debits: ${formatINR(widget.account['total_debits'] ?? 0)}
Generated On: $nowStr | Total Transactions Exported: ${txnsToExport.length}
''';

    final rows = <List<dynamic>>[
      [
        'Transaction ID',
        'Value Date',
        'Transaction Type',
        'Dr / Cr',
        'Amount (INR)',
        'Branch ID',
        'Channel'
      ]
    ];

    for (final t in txnsToExport) {
      final rawType = (t['transaction_type'] ?? t['txn_type'] ?? '')
          .toString()
          .toUpperCase();
      final isCredit =
          rawType == 'DEPOSIT' || rawType == 'CR' || rawType == 'CREDIT';
      rows.add([
        t['transaction_id'] ?? '',
        t['transaction_date'] ?? t['txn_date'] ?? '',
        rawType,
        isCredit ? 'CREDIT' : 'DEBIT',
        t['amount'] ?? 0,
        t['branch_id'] ?? widget.branch.branchId,
        rawType == 'UPI' ? 'UPI / IMPS' : 'CORE BRANCH',
      ]);
    }

    await exportCsvFile(
      context: context,
      fileName: 'Sahyadri_eStatement_AC_$accId.csv',
      headerBanner: banner,
      rows: rows,
    );
  }

  @override
  Widget build(BuildContext context) {
    final accId = widget.account['account_id'].toString();
    final prof = kCustomerDirectory[accId];
    final holderName = prof?['name'] ?? 'Account Holder #$accId';
    final q = _searchQuery.trim().toLowerCase();

    final filteredTxns = _allAccountTransactions.where((t) {
      final rawType = (t['transaction_type'] ?? t['txn_type'] ?? '')
          .toString()
          .toUpperCase();
      if (_typeFilter != 'ALL' && rawType != _typeFilter) return false;
      if (q.isEmpty) return true;
      final txnId = (t['transaction_id'] ?? '').toString().toLowerCase();
      final date = (t['transaction_date'] ?? t['txn_date'] ?? '')
          .toString()
          .toLowerCase();
      final amt = (t['amount'] ?? '').toString().toLowerCase();
      return txnId.contains(q) ||
          date.contains(q) ||
          amt.contains(q) ||
          rawType.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF091E3A),
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(holderName,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text(
                'A/C $accId • ${widget.branch.city} (${widget.branch.branchCode})',
                style: const TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_rounded),
            tooltip: 'Download e-Statement',
            onPressed: () => _exportEStatement(filteredTxns),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchFullCustomerLedger,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Color(0xFF091E3A),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'IFSC: ${widget.branch.ifsc}',
                        style: const TextStyle(
                            color: Color(0xFFFFD54F),
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                      ),
                      Text(
                        prof?['phone'] ?? '',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text('Current Ledger Balance',
                      style: TextStyle(color: Colors.white60, fontSize: 12)),
                  Text(
                    formatINR(widget.account['net_balance'] ?? 0),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white10,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Total Deposits',
                                  style: TextStyle(
                                      color: Colors.white60, fontSize: 11)),
                              Text(
                                formatINR(widget.account['total_credits'] ?? 0),
                                style: const TextStyle(
                                  color: Colors.tealAccent,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white10,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Total Outflows',
                                  style: TextStyle(
                                      color: Colors.white60, fontSize: 11)),
                              Text(
                                formatINR(widget.account['total_debits'] ?? 0),
                                style: const TextStyle(
                                  color: Color(0xFFFF8A80),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFFD54F),
                        foregroundColor: const Color(0xFF091E3A),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _isLoadingTxns
                          ? null
                          : () => _exportEStatement(filteredTxns),
                      icon: const Icon(Icons.file_download_outlined),
                      label: Text(
                        'Export Official e-Statement (${filteredTxns.length} Txns)',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  hintText: 'Search by Txn ID, date, amount, or type...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: ['ALL', 'DEPOSIT', 'UPI', 'TRANSFER', 'WITHDRAWAL']
                    .map((filter) {
                  final selected = _typeFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        filter == 'ALL' ? 'All' : filter,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? Colors.white
                              : const Color(0xFF091E3A),
                        ),
                      ),
                      selected: selected,
                      selectedColor: const Color(0xFF091E3A),
                      backgroundColor: Colors.white,
                      onSelected: (_) => setState(() => _typeFilter = filter),
                    ),
                  );
                }).toList(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Complete Ledger Activity',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF091E3A),
                    ),
                  ),
                  Text(
                    'Showing ${filteredTxns.length} of ${_allAccountTransactions.length}',
                    style:
                        const TextStyle(fontSize: 12, color: Colors.blueGrey),
                  ),
                ],
              ),
            ),
            if (_isLoadingTxns)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_txnError != null)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text('Error loading ledger: $_txnError')),
              )
            else if (filteredTxns.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('No ledger transactions found.')),
              )
            else
              ...filteredTxns.map((txn) {
                final rawType = (txn['transaction_type'] ?? txn['txn_type'] ?? '')
                    .toString()
                    .toUpperCase();
                final isCredit = rawType == 'DEPOSIT' ||
                    rawType == 'CR' ||
                    rawType == 'CREDIT';
                final date = (txn['transaction_date'] ?? txn['txn_date'] ?? '')
                    .toString();
                final txnId = (txn['transaction_id'] ?? '').toString();

                return Container(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isCredit
                          ? const Color(0xFFE8F5E9)
                          : const Color(0xFFFFEBEE),
                      child: Icon(
                        isCredit
                            ? Icons.south_west_rounded
                            : Icons.north_east_rounded,
                        color: isCredit
                            ? const Color(0xFF2E7D32)
                            : const Color(0xFFC62828),
                        size: 18,
                      ),
                    ),
                    title: Text(
                      '$rawType  •  $txnId',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: Color(0xFF091E3A),
                      ),
                    ),
                    subtitle: Text(
                      'Value Date: $date  •  ${widget.branch.branchCode}',
                      style:
                          const TextStyle(fontSize: 11, color: Colors.blueGrey),
                    ),
                    trailing: Text(
                      '${isCredit ? '+' : '-'} ${formatINR(txn['amount'] ?? 0)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: isCredit
                            ? const Color(0xFF1B5E20)
                            : const Color(0xFFB71C1C),
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// PORTAL B: DEVELOPER & DATA OPS CONSOLE (DATA PIPELINE ACTIVITY ONLY)
// ============================================================================
class DeveloperConsoleScreen extends StatefulWidget {
  final String developerId;
  final VoidCallback onLogout;

  const DeveloperConsoleScreen({
    super.key,
    required this.developerId,
    required this.onLogout,
  });

  @override
  State<DeveloperConsoleScreen> createState() => _DeveloperConsoleScreenState();
}

class _DeveloperConsoleScreenState extends State<DeveloperConsoleScreen> {
  int _tabIndex = 0; // 0 = Warehouse & Branches, 1 = DQ & AML Alerts, 2 = Executions & Audit
  String _opsSearchQuery = '';
  final _searchCtrl = TextEditingController();

  bool _isLoading = true;
  String? _errorMessage;

  Map<String, dynamic> _historyStats = {};
  List<dynamic> _branchSummaries = [];
  List<dynamic> _dqResults = [];
  List<dynamic> _alerts = [];
  List<dynamic> _executions = [];
  List<dynamic> _auditLogs = [];

  @override
  void initState() {
    super.initState();
    _loadTelemetryData();
  }

  Future<List<dynamic>> _getEndpointSafe(String path) async {
    try {
      final uri = Uri.parse('${AppConfig.apiUrl}$path');
      final res = await http.get(uri).timeout(const Duration(seconds: 60));
      if (res.statusCode != 200) return [];
      final decoded = jsonDecode(res.body);
      return decoded is List ? decoded : [];
    } catch (_) {
      return [];
    }
  }

  Future<void> _loadTelemetryData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final healthUri = Uri.parse('${AppConfig.apiUrl}/health');
      final healthRes =
          await http.get(healthUri).timeout(const Duration(seconds: 60));
      if (healthRes.statusCode != 200) {
        throw Exception('API Health Check Failed (${healthRes.statusCode})');
      }

      final historyList = await _getEndpointSafe('/history');
      final branches = await _getEndpointSafe('/branches');
      final dq = await _getEndpointSafe('/dq');
      final alerts = await _getEndpointSafe('/alerts');
      final executions = await _getEndpointSafe('/executions');
      final audit = await _getEndpointSafe('/audit');

      if (!mounted) return;
      setState(() {
        _historyStats = historyList.isNotEmpty
            ? Map<String, dynamic>.from(historyList.first as Map)
            : {};
        _branchSummaries = branches;
        _dqResults = dq;
        _alerts = alerts;
        _executions = executions;
        _auditLogs = audit;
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

  void _exportOpsCsv() {
    if (_tabIndex == 0) {
      final rows = <List<dynamic>>[
        [
          'Branch ID',
          'Transaction Date',
          'Txn Count',
          'Total Credit',
          'Total Debit',
          'Total Volume'
        ]
      ];
      for (final b in _branchSummaries) {
        rows.add([
          b['branch_id'],
          b['transaction_date'],
          b['transaction_count'],
          b['total_credit'],
          b['total_debit'],
          b['total_volume'],
        ]);
      }
      exportCsvFile(
        context: context,
        fileName: 'DevOps_Branch_Aggregations.csv',
        headerBanner: 'SAHYADRI DATA OPS - WAREHOUSE & BRANCH AGGREGATIONS',
        rows: rows,
      );
    } else if (_tabIndex == 1) {
      final rows = <List<dynamic>>[
        [
          'Category',
          'Rule ID',
          'Detail / Description',
          'Severity / Target',
          'Status'
        ]
      ];
      for (final d in _dqResults) {
        rows.add([
          'DQ_RULE',
          d['rule_id'],
          d['description'],
          '${d['severity']} (Offending: ${d['offending_rows']})',
          d['status'],
        ]);
      }
      for (final a in _alerts) {
        rows.add([
          'AML_ALERT',
          a['rule_id'],
          a['detail'],
          'Account ${a['account_id']}',
          a['status'],
        ]);
      }
      exportCsvFile(
        context: context,
        fileName: 'DevOps_DQ_and_AML_Report.csv',
        headerBanner: 'SAHYADRI DATA OPS - DATA QUALITY & AML ENGINE REPORT',
        rows: rows,
      );
    } else {
      final rows = <List<dynamic>>[
        [
          'Log Type',
          'Execution / Audit ID',
          'Source / Triggered By',
          'Start / Run Time',
          'End Time',
          'Total / Read',
          'Success / Loaded',
          'Failed',
          'Status',
          'Error / Message'
        ]
      ];
      for (final ex in _executions) {
        rows.add([
          'PIPELINE_RUN',
          ex['execution_id'],
          ex['triggered_by'],
          ex['start_time'],
          ex['end_time'] ?? '',
          ex['total_records'],
          ex['success_records'],
          ex['failed_records'],
          ex['execution_status'],
          ex['error_summary'] ?? '',
        ]);
      }
      for (final l in _auditLogs) {
        rows.add([
          'FILE_STAGING',
          l['audit_id'],
          l['source_file'],
          l['run_ts'],
          '',
          l['rows_read'],
          l['rows_loaded'],
          0,
          l['status'],
          l['message'] ?? '',
        ]);
      }
      exportCsvFile(
        context: context,
        fileName: 'DevOps_Pipeline_Executions_and_Audit.csv',
        headerBanner:
            'SAHYADRI DATA OPS - PIPELINE EXECUTION & INGESTION AUDIT LOG',
        rows: rows,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final openAlerts = _alerts
        .where((a) => (a['status'] ?? '').toString().toUpperCase() == 'NEW')
        .length;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B192C),
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Data Engineering & Ops Console',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              'Dev: ${widget.developerId} • ENV: ${AppConfig.appEnv.toUpperCase()}',
              style: const TextStyle(fontSize: 11, color: Color(0xFF4DD0E1)),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share_rounded),
            tooltip: 'Export Ops Telemetry CSV',
            onPressed: _exportOpsCsv,
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Exit Developer Console',
            onPressed: widget.onLogout,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadTelemetryData,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    children: [
                      Center(
                        child: Column(
                          children: [
                            const Icon(Icons.error_outline,
                                size: 48, color: Colors.red),
                            const SizedBox(height: 12),
                            Text('Telemetry Error: $_errorMessage'),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: _loadTelemetryData,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    ],
                  )
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (v) => setState(() => _opsSearchQuery = v),
                          decoration: InputDecoration(
                            hintText:
                                'Filter execution IDs, rules, source files, or branches...',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _opsSearchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() => _opsSearchQuery = '');
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: _tabIndex == 0
                            ? _buildWarehouseTab()
                            : _tabIndex == 1
                                ? _buildDqAndAlertsTab()
                                : _buildEtlAuditTab(),
                      ),
                    ],
                  ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.storage_outlined),
            selectedIcon: Icon(Icons.storage),
            label: 'Warehouse',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: openAlerts > 0,
              label: Text('$openAlerts'),
              child: const Icon(Icons.gpp_maybe_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: openAlerts > 0,
              label: Text('$openAlerts'),
              child: const Icon(Icons.gpp_maybe),
            ),
            label: 'DQ & Alerts',
          ),
          const NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: 'ETL & Runs',
          ),
        ],
      ),
    );
  }

  Widget _buildWarehouseTab() {
    final q = _opsSearchQuery.trim().toLowerCase();
    final filteredBranches = _branchSummaries.where((b) {
      if (q.isEmpty) return true;
      return b.toString().toLowerCase().contains(q);
    }).toList();

    final totalRows = _historyStats['total_records'] ?? 0;
    final activeAccts = _historyStats['active_accounts'] ?? 0;
    final grossVol = formatINR(_historyStats['gross_volume'] ?? 0);
    final lastSync = (_historyStats['last_warehouse_sync'] ?? 'N/A')
        .toString()
        .replaceAll('T', ' ');

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0B192C), Color(0xFF1E3E62)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'transactions_hist Warehouse State',
                style: TextStyle(color: Color(0xFF4DD0E1), fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                '$totalRows Upserted Records',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Gross Volume: $grossVol  •  $activeAccts Distinct Keys\nLast Sync: $lastSync',
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Daily Branch Aggregation View (v_branch_daily_summary)',
          style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0B192C)),
        ),
        const SizedBox(height: 8),
        ...filteredBranches.map((b) => Card(
              elevation: 0,
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFE0F7FA),
                  child: Text(
                    'B${b['branch_id']}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: Color(0xFF006064)),
                  ),
                ),
                title: Text(
                  'Branch ID: ${b['branch_id']}  •  Date: ${b['transaction_date']}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 13),
                ),
                subtitle: Text(
                  'Txns: ${b['transaction_count']}  |  Vol: ${formatINR(b['total_volume'] ?? 0)}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildDqAndAlertsTab() {
    final q = _opsSearchQuery.trim().toLowerCase();
    final filteredDq = _dqResults
        .where((d) => q.isEmpty || d.toString().toLowerCase().contains(q))
        .toList();
    final filteredAlerts = _alerts
        .where((a) => q.isEmpty || a.toString().toLowerCase().contains(q))
        .toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Data Quality Engine (dq_results • R0–R6)',
          style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0B192C)),
        ),
        const SizedBox(height: 8),
        ...filteredDq.map((dq) {
          final offending = dq['offending_rows'] ?? 0;
          final isPass =
              (dq['status'] ?? '').toString().toUpperCase() == 'PASS' &&
                  offending == 0;
          return Card(
            elevation: 0,
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: isPass
                    ? const Color(0xFFE8F5E9)
                    : const Color(0xFFFFEBEE),
                child: Text(
                  '${dq['rule_id']}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: isPass ? Colors.green.shade800 : Colors.red.shade800,
                  ),
                ),
              ),
              title: Text('${dq['description']}',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600)),
              subtitle: Text(
                  'Severity: ${dq['severity']} • Offending Rows: $offending'),
              trailing: Text(
                '${dq['status']}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isPass ? Colors.green.shade700 : Colors.red.shade700,
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        const Text(
          'AML / Fraud Rules Engine (alerts • A1–A2)',
          style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0B192C)),
        ),
        const SizedBox(height: 8),
        ...filteredAlerts.map((al) => Card(
              elevation: 0,
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFFF3E0),
                  child: Icon(Icons.warning_amber_rounded,
                      color: Color(0xFFEF6C00)),
                ),
                title: Text('[${al['rule_id']}] Target Key: ${al['account_id']}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${al['detail']} • ${al['alert_date']}'),
                trailing: Text('${al['status']}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 11)),
              ),
            )),
      ],
    );
  }

  Color _statusBadgeColor(String status) {
    switch (status.toUpperCase()) {
      case 'SUCCESS':
        return const Color(0xFF1B5E20);
      case 'PARTIAL':
        return const Color(0xFFE65100);
      case 'FAILED':
        return const Color(0xFFB71C1C);
      default:
        return const Color(0xFF0277BD);
    }
  }

  Color _statusBgColor(String status) {
    switch (status.toUpperCase()) {
      case 'SUCCESS':
        return const Color(0xFFE8F5E9);
      case 'PARTIAL':
        return const Color(0xFFFFF3E0);
      case 'FAILED':
        return const Color(0xFFFFEBEE);
      default:
        return const Color(0xFFE1F5FE);
    }
  }

  Widget _buildEtlAuditTab() {
    final q = _opsSearchQuery.trim().toLowerCase();
    final filteredExecutions = _executions
        .where((e) => q.isEmpty || e.toString().toLowerCase().contains(q))
        .toList();
    final filteredAudit = _auditLogs
        .where((l) => q.isEmpty || l.toString().toLowerCase().contains(q))
        .toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Pipeline Execution Runs (pipeline_execution_logs)',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0B192C)),
            ),
            Text(
              '${filteredExecutions.length} runs',
              style: const TextStyle(fontSize: 11, color: Colors.blueGrey),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (filteredExecutions.isEmpty)
          const Card(
            elevation: 0,
            color: Colors.white,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No pipeline execution runs recorded yet in pipeline_execution_logs.',
                style: TextStyle(fontSize: 12, color: Colors.blueGrey),
              ),
            ),
          )
        else
          ...filteredExecutions.map((ex) {
            final status =
                (ex['execution_status'] ?? 'RUNNING').toString().toUpperCase();
            final startStr =
                (ex['start_time'] ?? '').toString().replaceAll('T', ' ');
            final endStr =
                (ex['end_time'] ?? 'In Progress').toString().replaceAll('T', ' ');
            final duration = ex['duration_sec'] ?? 0;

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
                            '${ex['execution_id']}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: Color(0xFF0B192C),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: _statusBgColor(status),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            status,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: _statusBadgeColor(status),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Start: $startStr  •  Duration: ${duration}s\nEnd: $endStr  •  By: ${ex['triggered_by'] ?? 'ETL'}',
                      style:
                          const TextStyle(fontSize: 11, color: Colors.blueGrey),
                    ),
                    const Divider(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _execCounter('Total', '${ex['total_records'] ?? 0}',
                            const Color(0xFF0B192C)),
                        _execCounter('Success', '${ex['success_records'] ?? 0}',
                            const Color(0xFF1B5E20)),
                        _execCounter('Failed', '${ex['failed_records'] ?? 0}',
                            const Color(0xFFB71C1C)),
                      ],
                    ),
                    if (ex['error_summary'] != null &&
                        ex['error_summary'].toString().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Error: ${ex['error_summary']}',
                        style: const TextStyle(
                            fontSize: 11, color: Color(0xFFB71C1C)),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 14),
        const Text(
          'Per-File Ingestion Audit (ingestion_audit)',
          style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0B192C)),
        ),
        const SizedBox(height: 8),
        ...filteredAudit.map((log) => Card(
              elevation: 0,
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.check_circle, color: Colors.green),
                title: Text('${log['source_file']} → ${log['target_table']}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13)),
                subtitle: Text(
                    'Read: ${log['rows_read']} | Loaded: ${log['rows_loaded']} | ${log['run_ts']}'),
                trailing: Text('${log['status']}',
                    style: const TextStyle(
                        color: Colors.green, fontWeight: FontWeight.bold)),
              ),
            )),
      ],
    );
  }

  Widget _execCounter(String label, String val, Color color) {
    return Column(
      children: [
        Text(
          val,
          style: TextStyle(
              fontSize: 15, fontWeight: FontWeight.bold, color: color),
        ),
        Text(label,
            style: const TextStyle(fontSize: 11, color: Colors.blueGrey)),
      ],
    );
  }
}