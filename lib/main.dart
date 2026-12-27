import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import 'dart:math' as math;

import 'screens/jelajahi_balikpapan.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PapanRasaApp());
}

const Color skyBlue = Color(0xFF2196E8);
const Color darkBlue = Color(0xFF123B70);
const Color lightBlue = Color(0xFFEAF6FF);

class PapanRasaApp extends StatelessWidget {
  const PapanRasaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PapanRasa',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Arial',
        colorScheme: ColorScheme.fromSeed(seedColor: skyBlue),
        scaffoldBackgroundColor: const Color(0xFFF7FBFF),
      ),
      home: const AppGate(),
    );
  }
}

// ==========================================
// SPLASH SCREEN DAN PEMERIKSAAN LOGIN
// ==========================================

class AppGate extends StatefulWidget {
  const AppGate({super.key});

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  bool loading = true;
  bool isLoggedIn = false;
  bool firstRegistration = true;

  String userName = 'Pengguna PapanRasa';
  String currentUsername = '';
  String currentRole = 'user';

  @override
  void initState() {
    super.initState();
    _startApp();
  }

  Future<void> _startApp() async {
    final prefs = await SharedPreferences.getInstance();

    await loadFoods();
    await loadPromoVouchers();

    await Future.delayed(const Duration(seconds: 5));

    if (!mounted) return;

    final rawAccounts = prefs.getString('papanrasaAccounts');
    final accounts = rawAccounts == null
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(jsonDecode(rawAccounts));

    final loggedIn = prefs.getBool('isLoggedIn') ?? false;

    setState(() {
      firstRegistration = accounts.isEmpty;
      isLoggedIn = loggedIn;
      currentUsername = prefs.getString('currentUsername') ?? '';
      currentRole = prefs.getString('currentRole') ?? 'user';
      userName = prefs.getString('sessionName') ?? 'Pengguna PapanRasa';
      loading = false;
    });
  }

  Future<void> _completeLogin({
    required String username,
    required String name,
    required String role,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool('isLoggedIn', true);
    await prefs.setString('currentUsername', username);
    await prefs.setString('currentRole', role);
    await prefs.setString('sessionName', name);

    if (!mounted) return;

    setState(() {
      currentUsername = username;
      currentRole = role;
      userName = name;
      isLoggedIn = true;
    });
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool('isLoggedIn', false);
    await prefs.remove('currentUsername');
    await prefs.remove('currentRole');
    await prefs.remove('sessionName');

    if (!mounted) return;

    setState(() {
      isLoggedIn = false;
      currentUsername = '';
      currentRole = 'user';
    });
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const SplashPage();

    if (!isLoggedIn) {
      return LoginPage(
        initialRegister: firstRegistration,
        onAuthenticated: _completeLogin,
      );
    }

    if (currentRole == 'admin') {
      return AdminDashboard(username: currentUsername, onLogout: _logout);
    }

    return HomePage(
      userName: userName,
      username: currentUsername,
      onLogout: _logout,
    );
  }
}

class LoginPage extends StatefulWidget {
  final bool initialRegister;

  final Future<void> Function({
    required String username,
    required String name,
    required String role,
  })
  onAuthenticated;

  const LoginPage({
    super.key,
    required this.initialRegister,
    required this.onAuthenticated,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final nameController = TextEditingController();
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();

  bool isRegister = false;
  bool isProcessing = false;
  bool obscurePassword = true;

  @override
  void initState() {
    super.initState();
    isRegister = widget.initialRegister;
  }

  @override
  void dispose() {
    nameController.dispose();
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    final name = nameController.text.trim();
    final username = usernameController.text.trim().toLowerCase();
    final password = passwordController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      _showMessage('Username dan password harus diisi.');
      return;
    }

    if (isRegister && name.isEmpty) {
      _showMessage('Nama lengkap harus diisi.');
      return;
    }

    if (isRegister && !RegExp(r'^\d{6}$').hasMatch(password)) {
      _showMessage('Password pendaftaran harus terdiri dari 6 angka.');
      return;
    }

    if (username == 'adminsalsa' || username == 'adminbila') {
      if (isRegister) {
        _showMessage('Username tersebut khusus untuk Admin.');
        return;
      }
    }

    setState(() => isProcessing = true);

    try {
      final prefs = await SharedPreferences.getInstance();

      final rawAccounts = prefs.getString('papanrasaAccounts');
      final accounts = rawAccounts == null
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(jsonDecode(rawAccounts));

      if (isRegister) {
        if (accounts.containsKey(username)) {
          _showMessage('Username sudah digunakan. Silakan pilih yang lain.');
          return;
        }

        accounts[username] = {
          'name': name,
          'username': username,
          'password': password,
        };

        await prefs.setString('papanrasaAccounts', jsonEncode(accounts));

        await widget.onAuthenticated(
          username: username,
          name: name,
          role: 'user',
        );
      } else {
        // Login Admin
        if ((username == 'adminsalsa' || username == 'adminbila') &&
            password == 'papanrasa123') {
          await widget.onAuthenticated(
            username: username,
            name: username,
            role: 'admin',
          );
          return;
        }

        // Login User
        final account = accounts[username];

        if (account == null) {
          _showMessage('Akun belum terdaftar. Silakan daftar terlebih dahulu.');
          return;
        }

        final savedPassword = account['password']?.toString() ?? '';

        if (password != savedPassword) {
          _showMessage('Password yang dimasukkan salah.');
          return;
        }

        await widget.onAuthenticated(
          username: username,
          name: account['name']?.toString() ?? username,
          role: 'user',
        );
      }
    } catch (e) {
      _showMessage('Terjadi kesalahan: $e');
    } finally {
      if (mounted) {
        setState(() => isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF168BE0), Color(0xFF75C9FF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: const Icon(
                      Icons.restaurant_menu,
                      color: skyBlue,
                      size: 55,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'PapanRasa',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Text(
                    'Rasa Lokal, Cerita Istimewa',
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                  const SizedBox(height: 28),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isRegister ? 'Buat Akun Baru' : 'Selamat Datang!',
                          style: const TextStyle(
                            color: darkBlue,
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isRegister
                              ? 'Daftarkan akun untuk mulai menggunakan PapanRasa.'
                              : 'Login sebagai Admin atau User.',
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 22),

                        if (isRegister) ...[
                          const Text(
                            'Nama Lengkap',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: nameController,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              hintText: 'Masukkan nama lengkap',
                              prefixIcon: const Icon(Icons.badge_outlined),
                              filled: true,
                              fillColor: const Color(0xFFF4F8FC),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(13),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                        ],

                        const Text(
                          'Username',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: usernameController,
                          textCapitalization: TextCapitalization.none,
                          decoration: InputDecoration(
                            hintText: 'Masukkan username',
                            prefixIcon: const Icon(Icons.person_outline),
                            filled: true,
                            fillColor: const Color(0xFFF4F8FC),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(13),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        const Text(
                          'Password',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: passwordController,
                          obscureText: obscurePassword,
                          keyboardType: TextInputType.visiblePassword,
                          decoration: InputDecoration(
                            hintText: isRegister
                                ? 'Buat password 6 angka'
                                : 'Masukkan password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(
                                obscurePassword
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                              ),
                              onPressed: () {
                                setState(() {
                                  obscurePassword = !obscurePassword;
                                });
                              },
                            ),
                            filled: true,
                            fillColor: const Color(0xFFF4F8FC),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(13),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        if (isRegister) ...[
                          const SizedBox(height: 7),
                          const Text(
                            'Password harus berupa 6 angka.',
                            style: TextStyle(
                              color: Colors.black45,
                              fontSize: 11,
                            ),
                          ),
                        ],

                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: FilledButton(
                            onPressed: isProcessing ? null : _submit,
                            style: FilledButton.styleFrom(
                              backgroundColor: skyBlue,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                            child: isProcessing
                                ? const CircularProgressIndicator(
                                    color: Colors.white,
                                  )
                                : Text(
                                    isRegister ? 'Daftar Sekarang' : 'Login',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Center(
                          child: TextButton(
                            onPressed: isProcessing
                                ? null
                                : () {
                                    setState(() {
                                      isRegister = !isRegister;
                                      nameController.clear();
                                      usernameController.clear();
                                      passwordController.clear();
                                    });
                                  },
                            child: Text(
                              isRegister
                                  ? 'Sudah punya akun? Login'
                                  : 'Belum punya akun? Daftar',
                              style: const TextStyle(color: skyBlue),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'PapanRasa • Kuliner Lokal Balikpapan',
                    style: TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AdminDashboard extends StatefulWidget {
  final String username;
  final Future<void> Function() onLogout;

  const AdminDashboard({
    super.key,
    required this.username,
    required this.onLogout,
  });

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int totalUsers = 0;
  int totalOrders = 0;
  int processingOrders = 0;
  int totalRevenue = 0;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final prefs = await SharedPreferences.getInstance();

    int loadedUsers = 0;
    int loadedOrders = 0;
    int loadedProcessing = 0;
    int loadedRevenue = 0;

    // Menghitung akun pengguna.
    try {
      final rawAccounts = prefs.getString('papanrasaAccounts');

      if (rawAccounts != null) {
        final accounts = Map<String, dynamic>.from(jsonDecode(rawAccounts));
        loadedUsers = accounts.length;
      }
    } catch (e) {
      debugPrint('Gagal membaca pengguna: $e');
    }

    // Menghitung pesanan dan pendapatan.
    try {
      final rawOrders = prefs.getString('orderHistory');

      if (rawOrders != null) {
        final orders = jsonDecode(rawOrders) as List<dynamic>;

        loadedOrders = orders.length;

        for (final item in orders) {
          final order = Map<String, dynamic>.from(item as Map);
          final status = order['status']?.toString() ?? '';

          if (status != 'Selesai' && status != 'Dibatalkan') {
            loadedProcessing++;
          }

          if (status == 'Selesai') {
            final rawTotal = order['total']?.toString() ?? '0';
            final amount =
                int.tryParse(rawTotal.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

            loadedRevenue += amount;
          }
        }
      }
    } catch (e) {
      debugPrint('Gagal membaca statistik pesanan: $e');
    }

    if (!mounted) return;

    setState(() {
      totalUsers = loadedUsers;
      totalOrders = loadedOrders;
      processingOrders = loadedProcessing;
      totalRevenue = loadedRevenue;
      isLoading = false;
    });
  }

  String _formatRupiah(int amount) {
    return 'Rp${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
  }

  Future<void> _openPage(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));

    if (mounted) {
      await _loadStats();
    }
  }

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: darkBlue,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: skyBlue,
        foregroundColor: Colors.white,
        title: const Text(
          'Admin PapanRasa',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang statistik',
            onPressed: _loadStats,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadStats,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Selamat datang, ${widget.username}!',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: darkBlue,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Anda masuk sebagai Admin PapanRasa.',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 24),

            const Text(
              'Ringkasan Dashboard',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: darkBlue,
              ),
            ),
            const SizedBox(height: 12),

            if (isLoading)
              const Padding(
                padding: EdgeInsets.all(25),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth > 1000
                      ? 4
                      : constraints.maxWidth > 380
                      ? 2
                      : 1;

                  final cardWidth =
                      (constraints.maxWidth - (columns - 1) * 10) / columns;

                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      SizedBox(
                        width: cardWidth,
                        height: 115,
                        child: _statCard(
                          title: 'Total Menu',
                          value: '${foods.length}',
                          icon: Icons.restaurant_menu,
                          color: skyBlue,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        height: 115,
                        child: _statCard(
                          title: 'Total Pengguna',
                          value: '$totalUsers',
                          icon: Icons.people,
                          color: Colors.purple,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        height: 115,
                        child: _statCard(
                          title: 'Total Pesanan',
                          value: '$totalOrders',
                          icon: Icons.receipt_long,
                          color: Colors.orange,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        height: 115,
                        child: _statCard(
                          title: 'Pesanan Diproses',
                          value: '$processingOrders',
                          icon: Icons.local_shipping,
                          color: Colors.blue,
                        ),
                      ),
                      SizedBox(
                        width: constraints.maxWidth,
                        height: 105,
                        child: Card(
                          color: const Color(0xFFE8F7EF),
                          elevation: 1,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                const CircleAvatar(
                                  backgroundColor: Colors.white,
                                  child: Icon(
                                    Icons.payments,
                                    color: Colors.green,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Pendapatan Pesanan Selesai',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.black54,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        _formatRupiah(totalRevenue),
                                        style: const TextStyle(
                                          fontSize: 21,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF176B40),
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
                    ],
                  );
                },
              ),

            const SizedBox(height: 25),
            const Text(
              'Manajemen Aplikasi',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: darkBlue,
              ),
            ),
            const SizedBox(height: 12),

            Card(
              child: ListTile(
                leading: const Icon(Icons.restaurant, color: skyBlue),
                title: const Text(
                  'Kelola Menu',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  'Tambah, edit, dan hapus menu makanan atau produk UMKM.',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openPage(const AdminMenuPage()),
              ),
            ),
            const SizedBox(height: 12),

            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.confirmation_number_outlined,
                  color: skyBlue,
                ),
                title: const Text(
                  'Kelola Voucher & Promo',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  'Tambah, edit, aktifkan, dan hapus voucher promo.',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openPage(const AdminVouchersPage()),
              ),
            ),
            const SizedBox(height: 12),

            Card(
              child: ListTile(
                leading: const Icon(Icons.receipt_long, color: skyBlue),
                title: const Text(
                  'Kelola Pesanan',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  'Lihat detail pesanan dan perbarui status pesanan pelanggan.',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openPage(const AdminOrdersPage()),
              ),
            ),
            const SizedBox(height: 12),

            Card(
              child: ListTile(
                leading: const Icon(Icons.people_outline, color: skyBlue),
                title: const Text(
                  'Data Pengguna',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  'Lihat daftar akun User dan jumlah pesanan masing-masing.',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openPage(const AdminUsersPage()),
              ),
            ),

            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.report_problem_outlined,
                  color: skyBlue,
                ),
                title: const Text(
                  'Data Laporan Kendala',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  'Lihat laporan kendala dari User dan perbarui statusnya.',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openPage(const AdminComplaintReportsPage()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AdminComplaintReportsPage extends StatefulWidget {
  const AdminComplaintReportsPage({super.key});

  @override
  State<AdminComplaintReportsPage> createState() =>
      _AdminComplaintReportsPageState();
}

class _AdminComplaintReportsPageState extends State<AdminComplaintReportsPage> {
  List<Map<String, String>> reports = [];
  bool isLoading = true;

  final List<String> statuses = ['Baru', 'Diproses', 'Selesai'];

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('complaintReports');

    List<Map<String, String>> loadedReports = [];

    if (saved != null) {
      try {
        final decoded = jsonDecode(saved) as List<dynamic>;
        loadedReports = decoded.map((item) {
          return Map<String, String>.from(item as Map);
        }).toList();
      } catch (e) {
        debugPrint('Gagal membaca laporan kendala: $e');
      }
    }

    if (!mounted) return;

    setState(() {
      reports = loadedReports.reversed.toList();
      isLoading = false;
    });
  }

  Future<void> _updateStatus(
    Map<String, String> report,
    String newStatus,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('complaintReports');

    if (saved == null) return;

    try {
      final decoded = jsonDecode(saved) as List<dynamic>;
      final allReports = decoded.map((item) {
        return Map<String, String>.from(item as Map);
      }).toList();

      final index = allReports.indexWhere(
        (item) =>
            item['date'] == report['date'] &&
            item['username'] == report['username'] &&
            item['message'] == report['message'],
      );

      if (index == -1) return;

      allReports[index]['status'] = newStatus;

      await prefs.setString('complaintReports', jsonEncode(allReports));

      await _loadReports();
    } catch (e) {
      debugPrint('Gagal memperbarui status laporan: $e');
    }
  }

  String _formatDate(String? value) {
    if (value == null) return '-';

    final date = DateTime.tryParse(value);
    if (date == null) return '-';

    final localDate = date.toLocal();

    return '${localDate.day.toString().padLeft(2, '0')}/'
        '${localDate.month.toString().padLeft(2, '0')}/'
        '${localDate.year} '
        '${localDate.hour.toString().padLeft(2, '0')}:'
        '${localDate.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Data Laporan Kendala'),
        backgroundColor: skyBlue,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _loadReports,
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : reports.isEmpty
            ? ListView(
                children: const [
                  SizedBox(height: 150),
                  Icon(Icons.inbox_outlined, size: 65, color: Colors.grey),
                  SizedBox(height: 12),
                  Center(child: Text('Belum ada laporan kendala dari User.')),
                ],
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: reports.length,
                itemBuilder: (context, index) {
                  final report = reports[index];
                  final status = report['status'] ?? 'Baru';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 14),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.report_problem_outlined,
                                color: skyBlue,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  report['reporterName'] ?? 'User',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              Chip(
                                label: Text(status),
                                backgroundColor: status == 'Selesai'
                                    ? Colors.green.shade100
                                    : status == 'Diproses'
                                    ? Colors.orange.shade100
                                    : Colors.blue.shade100,
                              ),
                            ],
                          ),
                          const Divider(),
                          Text('Username: ${report['username'] ?? '-'}'),
                          const SizedBox(height: 5),
                          Text('Nomor pesanan: ${report['orderCode'] ?? '-'}'),
                          const SizedBox(height: 10),
                          const Text(
                            'Kendala:',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(report['message'] ?? '-'),
                          const SizedBox(height: 10),
                          Text(
                            'Tanggal: ${_formatDate(report['date'])}',
                            style: const TextStyle(
                              color: Colors.black54,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            value: statuses.contains(status) ? status : 'Baru',
                            decoration: const InputDecoration(
                              labelText: 'Perbarui status laporan',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: statuses.map((item) {
                              return DropdownMenuItem(
                                value: item,
                                child: Text(item),
                              );
                            }).toList(),
                            onChanged: (value) {
                              if (value != null) {
                                _updateStatus(report, value);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class UserComplaintReportsPage extends StatefulWidget {
  final String username;

  const UserComplaintReportsPage({super.key, required this.username});

  @override
  State<UserComplaintReportsPage> createState() =>
      _UserComplaintReportsPageState();
}

class _UserComplaintReportsPageState extends State<UserComplaintReportsPage> {
  List<Map<String, String>> reports = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('complaintReports');

    List<Map<String, String>> loadedReports = [];

    if (saved != null) {
      try {
        final decoded = jsonDecode(saved) as List<dynamic>;

        loadedReports = decoded
            .map((item) {
              return Map<String, String>.from(item as Map);
            })
            .where((report) {
              return report['username'] == widget.username;
            })
            .toList();
      } catch (e) {
        debugPrint('Gagal memuat riwayat laporan: $e');
      }
    }

    if (!mounted) return;

    setState(() {
      reports = loadedReports.reversed.toList();
      isLoading = false;
    });
  }

  String _formatDate(String? value) {
    if (value == null) return '-';

    final date = DateTime.tryParse(value);
    if (date == null) return '-';

    final localDate = date.toLocal();

    return '${localDate.day.toString().padLeft(2, '0')}/'
        '${localDate.month.toString().padLeft(2, '0')}/'
        '${localDate.year} '
        '${localDate.hour.toString().padLeft(2, '0')}:'
        '${localDate.minute.toString().padLeft(2, '0')}';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Selesai':
        return Colors.green;
      case 'Diproses':
        return Colors.orange;
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Laporan Saya'),
        backgroundColor: skyBlue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _loadReports,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadReports,
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : reports.isEmpty
            ? ListView(
                children: const [
                  SizedBox(height: 150),
                  Icon(Icons.inbox_outlined, size: 65, color: Colors.grey),
                  SizedBox(height: 12),
                  Center(child: Text('Kamu belum memiliki laporan kendala.')),
                ],
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: reports.length,
                itemBuilder: (context, index) {
                  final report = reports[index];
                  final status = report['status'] ?? 'Baru';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 14),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.report_problem_outlined,
                                color: skyBlue,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Laporan Kendala',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              Chip(
                                label: Text(
                                  status,
                                  style: TextStyle(
                                    color: _statusColor(status),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                backgroundColor: _statusColor(status)
                                    .withValues(alpha: 0.12),
                              ),
                            ],
                          ),
                          const Divider(),
                          Text('Nomor pesanan: ${report['orderCode'] ?? '-'}'),
                          const SizedBox(height: 10),
                          const Text(
                            'Kendala:',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 5),
                          Text(report['message'] ?? '-'),
                          const SizedBox(height: 12),
                          Text(
                            'Tanggal: ${_formatDate(report['date'])}',
                            style: const TextStyle(
                              color: Colors.black54,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class AdminOrdersPage extends StatefulWidget {
  const AdminOrdersPage({super.key});

  @override
  State<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends State<AdminOrdersPage> {
  List<Map<String, String>> allOrders = [];
  bool isLoading = true;

  final List<String> statuses = [
    'Menunggu pembayaran',
    'Pesanan diterima',
    'Diproses',
    'Siap diantar',
    'Dalam pengantaran',
    'Selesai',
    'Dibatalkan',
  ];

  @override
  void initState() {
    super.initState();
    _loadAllOrders();
  }

  Future<void> _loadAllOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('orderHistory');

    List<Map<String, String>> loadedOrders = [];

    if (saved != null) {
      try {
        final decoded = jsonDecode(saved) as List<dynamic>;
        loadedOrders = decoded.map((item) {
          return Map<String, String>.from(item as Map);
        }).toList();
      } catch (e) {
        debugPrint('Gagal membaca pesanan Admin: $e');
      }
    }

    if (!mounted) return;

    setState(() {
      allOrders = loadedOrders;
      isLoading = false;
    });
  }

  Future<void> _updateStatus(String orderCode, String newStatus) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('orderHistory');

    if (saved == null) return;

    try {
      final decoded = jsonDecode(saved) as List<dynamic>;
      final orders = decoded.map((item) {
        return Map<String, String>.from(item as Map);
      }).toList();

      final index = orders.indexWhere((order) => order['code'] == orderCode);

      if (index == -1) return;

      orders[index]['status'] = newStatus;

      await prefs.setString('orderHistory', jsonEncode(orders));

      if (!mounted) return;

      setState(() {
        final localIndex = allOrders.indexWhere(
          (order) => order['code'] == orderCode,
        );

        if (localIndex != -1) {
          allOrders[localIndex]['status'] = newStatus;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status pesanan berhasil diubah menjadi $newStatus.'),
        ),
      );
    } catch (e) {
      debugPrint('Gagal memperbarui status pesanan: $e');
    }
  }

  void _showOrderDetail(Map<String, String> order) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        Widget detail(String label, String value) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 115,
                  child: Text(
                    label,
                    style: const TextStyle(color: Colors.black54),
                  ),
                ),
                const Text(': '),
                Expanded(
                  child: Text(
                    value.isEmpty ? '-' : value,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          );
        }

        return AlertDialog(
          title: const Text('Detail Pesanan'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                detail('Kode pesanan', order['code'] ?? '-'),
                detail('Nama pelanggan', order['customerName'] ?? '-'),
                detail('Username', order['username'] ?? 'Tidak diketahui'),
                detail('Jumlah item', order['items'] ?? '-'),
                detail('Total', order['total'] ?? '-'),
                detail('Pembayaran', order['payment'] ?? '-'),
                detail('Pengantaran', order['delivery'] ?? '-'),
                detail('Penerima', order['receiverName'] ?? '-'),
                detail('Nomor HP', order['receiverPhone'] ?? '-'),
                detail('Alamat', order['address'] ?? '-'),
                detail('Catatan', order['note'] ?? '-'),
                detail('Status', order['status'] ?? '-'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  Color _statusColor(String status) {
    if (status == 'Selesai') return Colors.green;
    if (status == 'Dibatalkan') return Colors.red;
    if (status == 'Dalam pengantaran') return Colors.blue;
    if (status == 'Menunggu pembayaran') return Colors.orange;
    return skyBlue;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Pesanan'),
        backgroundColor: skyBlue,
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : allOrders.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 65,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Belum ada pesanan',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Pesanan pelanggan akan muncul di halaman ini.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadAllOrders,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: allOrders.length,
                itemBuilder: (context, index) {
                  final order = allOrders[index];
                  final status = order['status'] ?? 'Pesanan diterima';

                  final selectedStatus = statuses.contains(status)
                      ? status
                      : 'Pesanan diterima';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 14),
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.receipt_long, color: skyBlue),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  order['code'] ?? 'Tanpa kode',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 22),
                          Text(
                            order['customerName'] ?? 'Pelanggan lama',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Akun: ${order['username'] ?? 'Tidak diketahui'}',
                            style: const TextStyle(
                              color: Colors.black54,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text('Item: ${order['items'] ?? '-'}'),
                          Text('Total: ${order['total'] ?? '-'}'),
                          Text('Pembayaran: ${order['payment'] ?? '-'}'),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _statusColor(status)
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  status,
                                  style: TextStyle(
                                    color: _statusColor(status),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: selectedStatus,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Ubah status pesanan',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                            items: statuses.map((item) {
                              return DropdownMenuItem(
                                value: item,
                                child: Text(
                                  item,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (value) {
                              if (value != null && value != status) {
                                _updateStatus(order['code'] ?? '', value);
                              }
                            },
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => _showOrderDetail(order),
                              icon: const Icon(Icons.visibility_outlined),
                              label: const Text('Lihat Detail'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  List<Map<String, String>> users = [];
  Map<String, int> orderCounts = {};
  bool isLoading = true;

  final TextEditingController searchController = TextEditingController();
  String searchText = '';

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    final prefs = await SharedPreferences.getInstance();

    final rawAccounts = prefs.getString('papanrasaAccounts');
    final rawOrders = prefs.getString('orderHistory');

    List<Map<String, String>> loadedUsers = [];
    Map<String, int> counts = {};

    try {
      if (rawAccounts != null) {
        final decodedAccounts = Map<String, dynamic>.from(
          jsonDecode(rawAccounts),
        );

        loadedUsers = decodedAccounts.entries.map((entry) {
          final account = Map<String, dynamic>.from(entry.value as Map);

          return {
            'username': entry.key,
            'name': account['name']?.toString() ?? entry.key,
          };
        }).toList();
      }

      if (rawOrders != null) {
        final decodedOrders = jsonDecode(rawOrders) as List<dynamic>;

        for (final item in decodedOrders) {
          final order = Map<String, dynamic>.from(item as Map);
          final username = order['username']?.toString() ?? '';

          if (username.isNotEmpty) {
            counts[username] = (counts[username] ?? 0) + 1;
          }
        }
      }

      loadedUsers.sort((a, b) => (a['name'] ?? '').compareTo(b['name'] ?? ''));
    } catch (e) {
      debugPrint('Gagal memuat data pengguna: $e');
    }

    if (!mounted) return;

    setState(() {
      users = loadedUsers;
      orderCounts = counts;
      isLoading = false;
    });
  }

  void _showUserDetail(Map<String, String> user) {
    final username = user['username'] ?? '';
    final totalOrders = orderCounts[username] ?? 0;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Detail Pengguna'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleAvatar(
              radius: 28,
              backgroundColor: lightBlue,
              child: Icon(Icons.person, color: skyBlue, size: 32),
            ),
            const SizedBox(height: 16),
            Text(
              user['name'] ?? '-',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text('Username: $username'),
            const SizedBox(height: 8),
            Text('Jumlah pesanan: $totalOrders'),
            const SizedBox(height: 12),
            const Text(
              'Password pengguna tidak ditampilkan demi keamanan akun.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredUsers = users.where((user) {
      final name = (user['name'] ?? '').toLowerCase();
      final username = (user['username'] ?? '').toLowerCase();
      final query = searchText.toLowerCase();

      return name.contains(query) || username.contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Data Pengguna'),
        backgroundColor: skyBlue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _loadUsers,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadUsers,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    color: lightBlue,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 25,
                            backgroundColor: Colors.white,
                            child: Icon(Icons.people, color: skyBlue, size: 28),
                          ),
                          const SizedBox(width: 15),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Total Pengguna',
                                style: TextStyle(color: darkBlue),
                              ),
                              Text(
                                '${users.length} akun terdaftar',
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                  color: darkBlue,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: searchController,
                    onChanged: (value) {
                      setState(() {
                        searchText = value;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Cari nama atau username...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: searchText.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                searchController.clear();
                                setState(() {
                                  searchText = '';
                                });
                              },
                              icon: const Icon(Icons.close),
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Daftar Pengguna (${filteredUsers.length})',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: darkBlue,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (filteredUsers.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(30),
                      child: Column(
                        children: [
                          Icon(
                            Icons.person_search,
                            size: 55,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'Pengguna tidak ditemukan.',
                            style: TextStyle(color: Colors.black54),
                          ),
                        ],
                      ),
                    )
                  else
                    ...filteredUsers.map((user) {
                      final username = user['username'] ?? '';
                      final totalOrders = orderCounts[username] ?? 0;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: lightBlue,
                            child: Icon(Icons.person, color: skyBlue),
                          ),
                          title: Text(
                            user['name'] ?? '-',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text('@$username\n$totalOrders pesanan'),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _showUserDetail(user),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}

class AdminMenuPage extends StatefulWidget {
  const AdminMenuPage({super.key});

  @override
  State<AdminMenuPage> createState() => _AdminMenuPageState();
}

class _AdminMenuPageState extends State<AdminMenuPage> {
  final List<String> categories = [
    'Seafood',
    'Kuliner Makassar',
    'Kuliner Banjar',
    'Sarapan',
    'Bakso & Mie',
    'Ayam & Lalapan',
    'Jajanan',
    'Oleh-oleh',
    'Minuman',
    'Makanan Berat',
    'Kue & Roti',
    'Dessert',
    'Produk UMKM',
  ];

  Future<void> _openForm({FoodItem? food, int? index}) async {
    final result = await showDialog<FoodItem>(
      context: context,
      builder: (_) => AdminFoodFormDialog(categories: categories, food: food),
    );

    if (result == null) return;

    setState(() {
      if (index == null) {
        foods.add(result);
      } else {
        foods[index] = result;
      }
    });

    await saveFoods();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          index == null
              ? 'Menu berhasil ditambahkan.'
              : 'Menu berhasil diperbarui.',
        ),
      ),
    );
  }

  Future<void> _deleteFood(int index) async {
    final food = foods[index];

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Menu?'),
        content: Text('Apakah Anda yakin ingin menghapus "${food.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() {
      foods.removeAt(index);
    });

    await saveFoods();

    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Menu berhasil dihapus.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Menu'),
        backgroundColor: skyBlue,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: skyBlue,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Menu'),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: lightBlue,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'Total ${foods.length} menu makanan dan produk UMKM',
              style: const TextStyle(
                color: darkBlue,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          Expanded(
            child: foods.isEmpty
                ? const Center(child: Text('Belum ada menu.'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                    itemCount: foods.length,
                    itemBuilder: (context, index) {
                      final food = foods[index];

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 82,
                                height: 82,
                                child: FoodPhoto(
                                  url: food.image,
                                  foodName: food.name,
                                  category: food.category,
                                  height: 82,
                                  width: 82,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      food.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      food.category,
                                      style: const TextStyle(
                                        color: Colors.black54,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      food.price,
                                      style: const TextStyle(
                                        color: skyBlue,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      food.seller,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                children: [
                                  IconButton(
                                    tooltip: 'Edit menu',
                                    onPressed: () =>
                                        _openForm(food: food, index: index),
                                    icon: const Icon(
                                      Icons.edit,
                                      color: skyBlue,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Hapus menu',
                                    onPressed: () => _deleteFood(index),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class AdminVouchersPage extends StatefulWidget {
  const AdminVouchersPage({super.key});

  @override
  State<AdminVouchersPage> createState() => _AdminVouchersPageState();
}

class _AdminVouchersPageState extends State<AdminVouchersPage> {
  Future<void> _openForm({PromoVoucher? voucher, int? index}) async {
    final codeController = TextEditingController(text: voucher?.code ?? '');
    final titleController = TextEditingController(text: voucher?.title ?? '');
    final descriptionController = TextEditingController(
      text: voucher?.description ?? '',
    );
    final valueController = TextEditingController(
      text: voucher == null
          ? ''
          : voucher.type == 'shipping'
          ? ''
          : voucher.discountValue.toStringAsFixed(0),
    );

    String type = voucher?.type ?? 'percent';

    final result = await showDialog<PromoVoucher>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(voucher == null ? 'Tambah Voucher' : 'Edit Voucher'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: codeController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Kode Voucher',
                        hintText: 'Contoh: HEMAT20',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Nama Promo',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descriptionController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Deskripsi Promo',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: type,
                      decoration: const InputDecoration(
                        labelText: 'Jenis Voucher',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'percent',
                          child: Text('Diskon Persen'),
                        ),
                        DropdownMenuItem(
                          value: 'shipping',
                          child: Text('Gratis Ongkir'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => type = value);
                        }
                      },
                    ),
                    if (type == 'percent') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: valueController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Besaran Diskon (%)',
                          hintText: 'Contoh: 20',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () {
                    final code = codeController.text.trim().toUpperCase();
                    final title = titleController.text.trim();
                    final description = descriptionController.text.trim();
                    final discountValue =
                        double.tryParse(valueController.text.trim()) ?? 0;

                    if (code.isEmpty || title.isEmpty || description.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Semua kolom wajib diisi.'),
                        ),
                      );
                      return;
                    }

                    if (type == 'percent' &&
                        (discountValue <= 0 || discountValue > 100)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Diskon harus lebih dari 0 dan maksimal 100%.',
                          ),
                        ),
                      );
                      return;
                    }

                    final duplicate = promoVouchers.any(
                      (item) =>
                          item.code.toUpperCase() == code &&
                          item.code.toUpperCase() !=
                              (voucher?.code.toUpperCase() ?? ''),
                    );

                    if (duplicate) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Kode voucher sudah digunakan.'),
                        ),
                      );
                      return;
                    }

                    Navigator.pop(
                      dialogContext,
                      PromoVoucher(
                        code: code,
                        title: title,
                        description: description,
                        type: type,
                        discountValue: type == 'shipping' ? 0 : discountValue,
                        isActive: voucher?.isActive ?? true,
                      ),
                    );
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    codeController.dispose();
    titleController.dispose();
    descriptionController.dispose();
    valueController.dispose();

    if (result == null) return;

    setState(() {
      if (index == null) {
        promoVouchers.add(result);
      } else {
        promoVouchers[index] = result;
      }
    });

    await savePromoVouchers();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          index == null
              ? 'Voucher berhasil ditambahkan.'
              : 'Voucher berhasil diperbarui.',
        ),
      ),
    );
  }

  Future<void> _toggleVoucher(int index, bool value) async {
    final old = promoVouchers[index];

    setState(() {
      promoVouchers[index] = PromoVoucher(
        code: old.code,
        title: old.title,
        description: old.description,
        type: old.type,
        discountValue: old.discountValue,
        isActive: value,
      );
    });

    await savePromoVouchers();
  }

  Future<void> _deleteVoucher(int index) async {
    final voucher = promoVouchers[index];

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Voucher?'),
        content: Text(
          'Apakah kamu yakin ingin menghapus kode ${voucher.code}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() {
      promoVouchers.removeAt(index);
    });

    await savePromoVouchers();

    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Voucher berhasil dihapus.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Voucher & Promo'),
        backgroundColor: skyBlue,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: skyBlue,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Voucher'),
      ),
      body: promoVouchers.isEmpty
          ? const Center(child: Text('Belum ada voucher.'))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              itemCount: promoVouchers.length,
              itemBuilder: (context, index) {
                final voucher = promoVouchers[index];

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.confirmation_number,
                              color: skyBlue,
                              size: 32,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    voucher.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    voucher.code,
                                    style: const TextStyle(
                                      color: skyBlue,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    voucher.type == 'shipping'
                                        ? 'Gratis ongkir'
                                        : 'Diskon ${voucher.discountValue.toStringAsFixed(0)}%',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: voucher.isActive,
                              activeThumbColor: skyBlue,
                              onChanged: (value) =>
                                  _toggleVoucher(index, value),
                            ),
                          ],
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            voucher.description,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        const Divider(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton.icon(
                              onPressed: () =>
                                  _openForm(voucher: voucher, index: index),
                              icon: const Icon(Icons.edit, size: 18),
                              label: const Text('Edit'),
                            ),
                            TextButton.icon(
                              onPressed: () => _deleteVoucher(index),
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                                size: 18,
                              ),
                              label: const Text(
                                'Hapus',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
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

class AdminFoodFormDialog extends StatefulWidget {
  final List<String> categories;
  final FoodItem? food;

  const AdminFoodFormDialog({super.key, required this.categories, this.food});

  @override
  State<AdminFoodFormDialog> createState() => _AdminFoodFormDialogState();
}

class _AdminFoodFormDialogState extends State<AdminFoodFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController nameController;
  late final TextEditingController sellerController;
  late final TextEditingController priceController;
  late final TextEditingController imageController;
  late final TextEditingController addressController;
  late final TextEditingController descriptionController;
  late final TextEditingController portionController;
  late final TextEditingController ingredientsController;
  late final TextEditingController spiceController;
  late final TextEditingController hoursController;
  late final TextEditingController stockController;

  late String selectedCategory;

  @override
  void initState() {
    super.initState();

    final food = widget.food;

    nameController = TextEditingController(text: food?.name ?? '');
    sellerController = TextEditingController(text: food?.seller ?? '');
    priceController = TextEditingController(
      text: food?.price.replaceAll(RegExp(r'[^0-9]'), '') ?? '',
    );
    imageController = TextEditingController(text: food?.image ?? '');
    addressController = TextEditingController(text: food?.address ?? '');
    descriptionController = TextEditingController(
      text: food?.description ?? '',
    );
    portionController = TextEditingController(text: food?.portion ?? '1 porsi');
    ingredientsController = TextEditingController(
      text: food?.ingredients ?? 'Komposisi mengikuti racikan penjual',
    );
    spiceController = TextEditingController(
      text: food?.spiceLevel ?? 'Menyesuaikan menu',
    );
    hoursController = TextEditingController(
      text: food?.operatingHours ?? 'Belum dicantumkan oleh penjual',
    );
    stockController = TextEditingController(
      text: (food?.stock ?? 50).toString(),
    );

    selectedCategory = widget.categories.contains(food?.category)
        ? food!.category
        : widget.categories.first;
  }

  @override
  void dispose() {
    nameController.dispose();
    sellerController.dispose();
    priceController.dispose();
    imageController.dispose();
    addressController.dispose();
    descriptionController.dispose();
    portionController.dispose();
    ingredientsController.dispose();
    spiceController.dispose();
    hoursController.dispose();
    stockController.dispose();
    super.dispose();
  }

  String _formatPrice(String value) {
    final number = int.parse(value);
    final formatted = number.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
    return 'Rp$formatted';
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final priceNumber = int.tryParse(priceController.text.trim());

    if (priceNumber == null || priceNumber <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Harga harus lebih dari nol.')),
      );
      return;
    }

    final oldFood = widget.food;

    final newFood = FoodItem(
      name: nameController.text.trim(),
      seller: sellerController.text.trim(),
      price: _formatPrice(priceController.text.trim()),
      rating: oldFood?.rating ?? '5.0',
      image: imageController.text.trim(),
      category: selectedCategory,
      address: addressController.text.trim(),
      description: descriptionController.text.trim(),
      portion: portionController.text.trim(),
      ingredients: ingredientsController.text.trim(),
      spiceLevel: spiceController.text.trim(),
      operatingHours: hoursController.text.trim(),
      stock: int.tryParse(stockController.text.trim()) ?? 0,
    );

    Navigator.pop(context, newFood);
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? hint,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return '$label harus diisi';
          }
          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.food == null ? 'Tambah Menu' : 'Edit Menu'),
      content: SizedBox(
        width: 500,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field('Nama Menu', nameController),
                _field('Nama Penjual', sellerController),
                _field(
                  'Harga (angka saja)',
                  priceController,
                  keyboardType: TextInputType.number,
                  hint: 'Contoh: 25000',
                ),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Kategori',
                    border: OutlineInputBorder(),
                  ),
                  items: widget.categories.map((category) {
                    return DropdownMenuItem(
                      value: category,
                      child: Text(category),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => selectedCategory = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                _field('Alamat Penjual', addressController),
                _field('Deskripsi Menu', descriptionController, maxLines: 3),
                _field('Porsi', portionController),
                _field('Komposisi', ingredientsController),
                _field('Tingkat Kepedasan', spiceController),
                _field('Jam Operasional', hoursController),
                _field(
                  'Jumlah Stok (porsi)',
                  stockController,
                  keyboardType: TextInputType.number,
                  hint: 'Contoh: 50',
                ),
                _field(
                  'Lokasi Gambar (opsional)',
                  imageController,
                  hint: 'Contoh: assets/foods/nama_gambar.jpg',
                ),
                const Text(
                  'Kosongkan lokasi gambar jika ingin menggunakan gambar kartun otomatis.',
                  style: TextStyle(color: Colors.black54, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: skyBlue,
            foregroundColor: Colors.white,
          ),
          onPressed: _save,
          child: const Text('Simpan Menu'),
        ),
      ],
    );
  }
}

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF168BE0), Color(0xFF75C9FF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            const Positioned(
              top: 75,
              left: 35,
              child: Text('🍃', style: TextStyle(fontSize: 45)),
            ),
            const Positioned(
              top: 160,
              right: 30,
              child: Text('🍜', style: TextStyle(fontSize: 55)),
            ),
            const Positioned(
              bottom: 130,
              left: 35,
              child: Text('🍓', style: TextStyle(fontSize: 45)),
            ),
            const Positioned(
              bottom: 75,
              right: 40,
              child: Text('🥗', style: TextStyle(fontSize: 55)),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Icon(
                      Icons.restaurant_menu,
                      color: skyBlue,
                      size: 65,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'PapanRasa',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Rasa Lokal, Cerita Istimewa',
                    style: TextStyle(color: Colors.white, fontSize: 15),
                  ),
                  const SizedBox(height: 35),
                  const SizedBox(
                    width: 25,
                    height: 25,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Aplikasi demo langsung masuk ke beranda setelah splash screen.

// ==========================================
// DATA MAKANAN
// ==========================================

class FoodItem {
  final String name;
  final String seller;
  final String price;
  final String rating;
  final String image;
  final String category;
  final String address;
  final String description;
  final String portion;
  final String ingredients;
  final String spiceLevel;
  final String operatingHours;
  final int stock;

  const FoodItem({
    required this.name,
    required this.seller,
    required this.price,
    required this.rating,
    required this.image,
    required this.category,
    required this.address,
    required this.description,
    this.portion = '1 porsi',
    this.ingredients = 'Komposisi mengikuti racikan penjual',
    this.spiceLevel = 'Menyesuaikan menu',
    this.operatingHours = 'Belum dicantumkan oleh penjual',
    this.stock = 50,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'seller': seller,
      'price': price,
      'rating': rating,
      'image': image,
      'category': category,
      'address': address,
      'description': description,
      'portion': portion,
      'ingredients': ingredients,
      'spiceLevel': spiceLevel,
      'operatingHours': operatingHours,
      'stock': stock,
    };
  }

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    return FoodItem(
      name: json['name'] ?? '',
      seller: json['seller'] ?? '',
      price: json['price'] ?? 'Rp0',
      rating: json['rating'] ?? '0',
      image: json['image'] ?? '',
      category: json['category'] ?? 'Produk UMKM',
      address: json['address'] ?? '',
      description: json['description'] ?? '',
      portion: json['portion'] ?? '1 porsi',
      ingredients: json['ingredients'] ?? '',
      spiceLevel: json['spiceLevel'] ?? '',
      operatingHours: json['operatingHours'] ?? '',
      stock: (json['stock'] as num?)?.toInt() ?? 50,
    );
  }
}

class FoodPhoto extends StatelessWidget {
  final String url;
  final String foodName;
  final String category;
  final double height;
  final double? width;
  final double radius;

  const FoodPhoto({
    super.key,
    required this.url,
    required this.foodName,
    required this.category,
    this.height = 110,
    this.width,
    this.radius = 14,
  });

  String _foodEmoji() {
    final n = foodName.toLowerCase();
    final c = category.toLowerCase();

    if (n.contains('kepiting')) return '🦀';
    if (n.contains('udang')) return '🍤';
    if (n.contains('cumi')) return '🦑';
    if (n.contains('ikan') || n.contains('haruan') || n.contains('lele'))
      return '🐟';
    if (n.contains('bakso') ||
        n.contains('soto') ||
        n.contains('coto') ||
        n.contains('sop') ||
        n.contains('rawon'))
      return '🍲';
    if (n.contains('mie') ||
        n.contains('mi ') ||
        n.contains('kwetiau') ||
        n.contains('bihun'))
      return '🍜';
    if (n.contains('ayam') || n.contains('bebek')) return '🍗';
    if (n.contains('nasi') || n.contains('lontong') || n.contains('ketupat'))
      return '🍛';
    if (n.contains('pisang')) return '🍌';
    if (n.contains('kepok') || n.contains('singkong') || n.contains('ubi'))
      return '🍠';
    if (n.contains('roti') || n.contains('mantau')) return '🍞';
    if (n.contains('donat') ||
        n.contains('kue') ||
        n.contains('bolu') ||
        n.contains('brownies') ||
        n.contains('puding'))
      return '🍰';
    if (n.contains('amplang') ||
        n.contains('kerupuk') ||
        n.contains('keripik') ||
        n.contains('peyek'))
      return '🍘';
    if (n.contains('es ') ||
        n.contains('jus') ||
        n.contains('teh') ||
        n.contains('kopi') ||
        n.contains('minuman'))
      return '🥤';

    if (c.contains('seafood')) return '🐟';
    if (c.contains('bakso') || c.contains('mie')) return '🍜';
    if (c.contains('sarapan')) return '🍳';
    if (c.contains('minuman')) return '🥤';
    if (c.contains('jajanan') || c.contains('oleh-oleh')) return '🍡';

    return '🍽️';
  }

  Widget _cartoonFallback() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        height: height,
        width: width,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFEAF6FF), Color(0xFFD3EBFF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: -height * 0.22,
              right: -height * 0.18,
              child: Container(
                width: height * 0.65,
                height: height * 0.65,
                decoration: const BoxDecoration(
                  color: Color(0x5574C9FF),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: height * 0.55,
                  height: height * 0.55,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFB7DFFF),
                      width: 3,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x220D477A),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Text(
                    _foodEmoji(),
                    style: TextStyle(fontSize: height * 0.30),
                  ),
                ),
                if (height >= 85) ...[
                  const SizedBox(height: 7),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      foodName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: darkBlue,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return _cartoonFallback();

    final ImageProvider imageProvider = url.startsWith('assets/')
        ? AssetImage(url)
        : NetworkImage(url);

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        height: height,
        width: width,
        child: Image(
          image: imageProvider,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _cartoonFallback(),
          loadingBuilder: (context, child, progress) => progress == null
              ? child
              : Container(
                  color: lightBlue,
                  alignment: Alignment.center,
                  child: const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
        ),
      ),
    );
  }
}

const List<FoodItem> baseFoods = [
  FoodItem(
    name: 'Kepiting Saus Lada Hitam',
    seller: 'Biru Laut Seafood Restaurant',
    price: 'Rp95.000',
    rating: '4.1',
    image: 'assets/foods/kepiting_lada_hitam.jpg',
    category: 'Seafood',
    address: 'Jl. Jenderal Sudirman No.1, Klandasan Ulu, Balikpapan Kota, Kalimantan Timur',
    description: 'Kepiting dimasak dengan saus lada hitam hingga bumbu meresap, menghasilkan rasa gurih dan aroma rempah yang kuat.',
  ),
  FoodItem(
    name: 'Udang Saus Mentega',
    seller: 'Biru Laut Seafood Restaurant',
    price: 'Rp68.000',
    rating: '4.1',
    image: 'assets/foods/udang_mentega.jpg',
    category: 'Seafood',
    address: 'Jl. Jenderal Sudirman No.1, Klandasan Ulu, Balikpapan Kota, Kalimantan Timur',
    description:
        'Udang dimasak dengan saus mentega yang gurih dan aroma harum.',
  ),
  FoodItem(
    name: 'Ikan Bakar Sambal Rica',
    seller: 'Biru Laut Seafood Restaurant',
    price: 'Rp58.000',
    rating: '4.1',
    image: 'assets/foods/ikan_bakar_rica.jpg',
    category: 'Seafood',
    address: 'Jl. Jenderal Sudirman No.1, Klandasan Ulu, Balikpapan Kota, Kalimantan Timur',
    description: 'Ikan bakar dengan sambal rica dan lalapan. Hidangan disiapkan dengan bumbu khas dan cocok dinikmati sebagai menu pilihan.',
  ),
  FoodItem(
    name: 'Cumi Goreng Tepung',
    seller: 'Biru Laut Seafood Restaurant',
    price: 'Rp48.000',
    rating: '4.1',
    image: 'assets/foods/cumi_goreng.jpg',
    category: 'Seafood',
    address: 'Jl. Jenderal Sudirman No.1, Klandasan Ulu, Balikpapan Kota, Kalimantan Timur',
    description: 'Cumi goreng tepung renyah dengan saus cocol. Hidangan disiapkan dengan bumbu khas dan cocok dinikmati sebagai menu pilihan.',
  ),
  FoodItem(
    name: 'Soto Banjar Ayam',
    seller: 'Paman Irsyad Soto Banjar Kampung Melayu',
    price: 'Rp28.000',
    rating: '4.7',
    image: 'assets/foods/soto_banjar_ayam.jpg',
    category: 'Kuliner Banjar',
    address: 'Jl. Sungai Ampal No.32 RT.54, Sumber Rejo, Balikpapan Tengah, Kalimantan Timur 76124',
    description: 'Soto Banjar berkuah rempah dengan suwiran ayam, perkedel, telur, dan ketupat.',
  ),
  FoodItem(
    name: 'Soto Banjar Ketupat',
    seller: 'Paman Irsyad Soto Banjar Kampung Melayu',
    price: 'Rp25.000',
    rating: '4.7',
    image: 'assets/foods/soto_banjar_ketupat.jpg',
    category: 'Kuliner Banjar',
    address: 'Jl. Sungai Ampal No.32 RT.54, Sumber Rejo, Balikpapan Tengah, Kalimantan Timur 76124',
    description: 'Soto Banjar dengan ketupat sebagai pilihan pengganti nasi. Hidangan disiapkan dengan bumbu khas dan cocok dinikmati sebagai menu pilihan.',
  ),
  FoodItem(
    name: 'Nasi Kuning Komplit',
    seller: 'Nasi Kuning H Daud',
    price: 'Rp25.000',
    rating: '4.0',
    image: 'assets/foods/nasi_kuning_komplit.jpg',
    category: 'Sarapan',
    address: 'Kawasan Damai, Balikpapan Selatan, Kota Balikpapan, Kalimantan Timur 76114',
    description: 'Nasi kuning dengan pilihan lauk dan pelengkap. Hidangan disiapkan dengan bumbu khas dan cocok dinikmati sebagai menu pilihan.',
  ),
  FoodItem(
    name: 'Lontong Sayur',
    seller: 'Nasi Kuning H Daud',
    price: 'Rp22.000',
    rating: '4.0',
    image: 'assets/foods/lontong_sayur.jpg',
    category: 'Sarapan',
    address: 'Kawasan Damai, Balikpapan Selatan, Kota Balikpapan, Kalimantan Timur 76114',
    description: 'Lontong disajikan dengan kuah sayur gurih dan pelengkap.',
  ),
  FoodItem(
    name: 'Nasi Kuning Haruan',
    seller: 'Depot Miki',
    price: 'Rp28.000',
    rating: '4.3',
    image: 'assets/foods/nasi_kuning_haruan.jpg',
    category: 'Sarapan',
    address: 'Jl. Jenderal Sudirman No.93, Klandasan Ilir, Balikpapan Kota, Kalimantan Timur',
    description: 'Nasi kuning dengan lauk ikan haruan. Nasi kuning dengan lauk ikan haruan yang gurih, cocok untuk sarapan atau makan siang.',
  ),
  FoodItem(
    name: 'Bakso Granat',
    seller: 'Bakso & Mie Pangsit Popeye',
    price: 'Rp30.000',
    rating: '4.4',
    image: 'assets/foods/bakso_granat.jpg',
    category: 'Bakso & Mie',
    address: 'Ruko Sentra Eropa Blok AA3 No.19, Balikpapan Baru, Damai, Balikpapan Kota, Kalimantan Timur 76136',
    description: 'Bakso dengan kuah gurih dan pilihan tingkat pedas. Hidangan disiapkan dengan bumbu khas dan cocok dinikmati sebagai menu pilihan.',
  ),
  FoodItem(
    name: 'Mie Pangsit Ayam',
    seller: 'Bakso & Mie Pangsit Popeye',
    price: 'Rp27.000',
    rating: '4.4',
    image: 'assets/foods/mie_pangsit_ayam.jpg',
    category: 'Bakso & Mie',
    address: 'Ruko Sentra Eropa Blok AA3 No.19, Balikpapan Baru, Damai, Balikpapan Kota, Kalimantan Timur 76136',
    description: 'Mie pangsit dengan ayam berbumbu dan sayuran. Hidangan disiapkan dengan bumbu khas dan cocok dinikmati sebagai menu pilihan.',
  ),
  FoodItem(
    name: 'Mie Ayam Bakso',
    seller: 'Mie Ayam Arjuno',
    price: 'Rp25.000',
    rating: '4.1',
    image: 'assets/foods/mie_ayam_bakso.jpg',
    category: 'Bakso & Mie',
    address: 'Balikpapan Baru, Jl. Belakang Mall BB, Damai, Balikpapan Kota, Kalimantan Timur 76114',
    description: 'Mie ayam dengan topping ayam berbumbu dan bakso. Hidangan disiapkan dengan bumbu khas dan cocok dinikmati sebagai menu pilihan.',
  ),
  FoodItem(
    name: 'Mie Yamin Manis',
    seller: 'Mie Ayam Arjuno',
    price: 'Rp24.000',
    rating: '4.1',
    image: 'assets/foods/mie_yamin.jpg',
    category: 'Bakso & Mie',
    address: 'Balikpapan Baru, Jl. Belakang Mall BB, Damai, Balikpapan Kota, Kalimantan Timur 76114',
    description: 'Mie yamin dengan rasa manis gurih. Hidangan disiapkan dengan bumbu khas dan cocok dinikmati sebagai menu pilihan.',
  ),
  FoodItem(
    name: 'Ayam Lalapan Sambal',
    seller: 'Ayam Lalapan Surabaya 86',
    price: 'Rp25.000',
    rating: '4.8',
    image: 'assets/foods/ayam_lalapan.jpg',
    category: 'Ayam & Lalapan',
    address: 'Jl. Pipit II No.42, Gunung Bahagia, Balikpapan Selatan, Kalimantan Timur 76114',
    description: 'Ayam goreng dengan nasi, sambal, dan lalapan segar. Hidangan disiapkan dengan bumbu khas dan cocok dinikmati sebagai menu pilihan.',
  ),
  FoodItem(
    name: 'Lele Goreng Lalapan',
    seller: 'Ayam Lalapan Surabaya 86',
    price: 'Rp22.000',
    rating: '4.8',
    image: 'assets/foods/lele_goreng.jpg',
    category: 'Ayam & Lalapan',
    address: 'Jl. Pipit II No.42, Gunung Bahagia, Balikpapan Selatan, Kalimantan Timur 76114',
    description: 'Lele goreng, nasi, sambal, dan lalapan. Hidangan disiapkan dengan bumbu khas dan cocok dinikmati sebagai menu pilihan.',
  ),
  FoodItem(
    name: 'Mantau Goreng',
    seller: 'Kedai Kopi Mantaw Canton',
    price: 'Rp18.000',
    rating: '4.5',
    image: 'assets/foods/mantau_goreng.jpg',
    category: 'Jajanan',
    address: 'Jl. Jenderal Sudirman, Balikpapan, Kalimantan Timur',
    description: 'Mantau goreng yang cocok dinikmati sebagai camilan. Mantau digoreng hingga bagian luar kecokelatan dan cocok dinikmati sebagai camilan.',
  ),
  FoodItem(
    name: 'Roti Bakar Srikaya',
    seller: 'Kedai Kopi Nam Min',
    price: 'Rp15.000',
    rating: '4.4',
    image: 'assets/foods/roti_bakar_srikaya.jpg',
    category: 'Jajanan',
    address: 'Jl. Pandan Sari No.37, Balikpapan, Kalimantan Timur',
    description: 'Roti panggang dengan selai srikaya. Hidangan disiapkan dengan bumbu khas dan cocok dinikmati sebagai menu pilihan.',
  ),
  FoodItem(
    name: 'Peyek Kepiting',
    seller: 'Kampoeng Timoer - Oleh Oleh Khas Balikpapan',
    price: 'Rp35.000',
    rating: '4.9',
    image: 'assets/foods/peyek_kepiting.jpg',
    category: 'Oleh-oleh',
    address: 'Jl. Tembus Strat II, Jl. Soekarno Hatta No.30, Gunung Samarinda, Balikpapan Utara, Kalimantan Timur 76125',
    description: 'Camilan oleh-oleh khas daerah dengan cita rasa gurih. Hidangan disiapkan dengan bumbu khas dan cocok dinikmati sebagai menu pilihan.',
  ),
  FoodItem(
    name: 'Amplang Ikan',
    seller: 'Kampoeng Timoer - Oleh Oleh Khas Balikpapan',
    price: 'Rp28.000',
    rating: '4.9',
    image: 'assets/foods/amplang_ikan.jpg',
    category: 'Oleh-oleh',
    address: 'Jl. Tembus Strat II, Jl. Soekarno Hatta No.30, Gunung Samarinda, Balikpapan Utara, Kalimantan Timur 76125',
    description: 'Kerupuk ikan khas Kalimantan Timur untuk camilan atau buah tangan. Hidangan disiapkan dengan bumbu khas dan cocok dinikmati sebagai menu pilihan.',
  ),
  FoodItem(
    name: 'Pisang Gapit Saus Gula Aren',
    seller: 'Sentra Oleh-Oleh Kebun Sayur',
    price: 'Rp18.000',
    rating: '4.5',
    image: 'assets/foods/pisang_gapit.jpg',
    category: 'Jajanan',
    address: 'Kawasan Kebun Sayur, Balikpapan Barat, Kalimantan Timur',
    description: 'Pisang bakar pipih dengan saus gula aren. Pisang bakar pipih dengan saus gula aren yang manis dan legit.',
  ),
  FoodItem(
    name: 'Es Kacang Merah',
    seller: 'Depot Cendrawasih',
    price: 'Rp18.000',
    rating: '4.4',
    image: 'assets/foods/es_kacang_merah.jpg',
    category: 'Minuman',
    address: 'Jl. Ahmad Yani, Karang Rejo, Balikpapan Tengah, Kalimantan Timur',
    description: 'Minuman dingin dengan kacang merah dan sirup. Hidangan disiapkan dengan bumbu khas dan cocok dinikmati sebagai menu pilihan.',
  ),
  FoodItem(
    name: 'Es Teh Lemon',
    seller: 'Kedai Kopi Nam Min',
    price: 'Rp12.000',
    rating: '4.4',
    image: 'assets/foods/es_teh_lemon.jpg',
    category: 'Minuman',
    address: 'Jl. Pandan Sari No.37, Balikpapan, Kalimantan Timur',
    description: 'Teh dingin dengan sentuhan lemon segar. Hidangan disiapkan dengan bumbu khas dan cocok dinikmati sebagai menu pilihan.',
  ),
  FoodItem(
    name: 'Coto Makassar',
    seller: 'Coto Makassar H. Kasim',
    price: 'Rp32.000',
    rating: '4.2',
    image: 'assets/foods/coto_makassar.jpg',
    category: 'Kuliner Makassar',
    address: 'Balikpapan, Kalimantan Timur',
    description: 'Coto Makassar berkuah rempah. Coto Makassar dengan kuah rempah yang kaya rasa, disajikan sebagai hidangan berkuah.',
  ),
];

class PromoVoucher {
  final String code;
  final String title;
  final String description;
  final String type;
  final double discountValue;
  final bool isActive;

  PromoVoucher({
    required this.code,
    required this.title,
    required this.description,
    required this.type,
    required this.discountValue,
    this.isActive = true,
  });

  Map<String, dynamic> toJson() {
    return {
      'code': code,
      'title': title,
      'description': description,
      'type': type,
      'discountValue': discountValue,
      'isActive': isActive,
    };
  }

  factory PromoVoucher.fromJson(Map<String, dynamic> json) {
    return PromoVoucher(
      code: json['code'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      type: json['type'] ?? 'percent',
      discountValue: (json['discountValue'] as num?)?.toDouble() ?? 0,
      isActive: json['isActive'] ?? true,
    );
  }
}

final List<PromoVoucher> promoVouchers = [
  PromoVoucher(
    code: 'RASALEZAT',
    title: 'Diskon 20% makanan',
    description: 'Diskon 20% untuk menu pilihan',
    type: 'percent',
    discountValue: 20,
  ),
  PromoVoucher(
    code: 'JAJANHEMAT',
    title: 'Diskon 10% jajanan',
    description: 'Untuk menu kategori jajanan',
    type: 'percent',
    discountValue: 10,
  ),
  PromoVoucher(
    code: 'HEMATONGKIR',
    title: 'Gratis ongkir',
    description: 'Bebas biaya pengiriman',
    type: 'shipping',
    discountValue: 0,
  ),
  PromoVoucher(
    code: 'SARAPANHEMAT',
    title: 'Diskon 15% sarapan',
    description: 'Gunakan untuk promo sarapan',
    type: 'percent',
    discountValue: 15,
  ),
  PromoVoucher(
    code: 'PAPANHEMAT',
    title: 'Diskon 10% pesanan',
    description: 'Diskon untuk pesanan pilihan',
    type: 'percent',
    discountValue: 10,
  ),
];

Future<void> savePromoVouchers() async {
  final prefs = await SharedPreferences.getInstance();

  final data = promoVouchers.map((voucher) => voucher.toJson()).toList();

  await prefs.setString('papanrasaVouchers', jsonEncode(data));
}

Future<void> loadPromoVouchers() async {
  final prefs = await SharedPreferences.getInstance();
  final savedData = prefs.getString('papanrasaVouchers');

  if (savedData == null) {
    await savePromoVouchers();
    return;
  }

  try {
    final decoded = jsonDecode(savedData) as List;

    final loadedVouchers = decoded.map((item) {
      return PromoVoucher.fromJson(Map<String, dynamic>.from(item));
    }).toList();

    promoVouchers
      ..clear()
      ..addAll(loadedVouchers);
  } catch (e) {
    debugPrint('Gagal memuat voucher: $e');
  }
}

final List<FoodItem> foods = [...baseFoods, ..._buildAdditionalFoods()];
Future<void> saveFoods() async {
  final prefs = await SharedPreferences.getInstance();

  final menuData = foods.map((food) => food.toJson()).toList();

  await prefs.setString('papanrasaFoods', jsonEncode(menuData));
}

Future<void> loadFoods() async {
  final prefs = await SharedPreferences.getInstance();
  final savedData = prefs.getString('papanrasaFoods');

  if (savedData == null) return;

  try {
    final decoded = jsonDecode(savedData) as List;

    final loadedFoods = decoded.map((item) {
      return FoodItem.fromJson(Map<String, dynamic>.from(item));
    }).toList();

    foods
      ..clear()
      ..addAll(loadedFoods);
  } catch (e) {
    debugPrint('Gagal memuat menu tersimpan: $e');
  }
}

String _foodImageFor(String name, String category) {
  final n = name.toLowerCase();

  // Periksa nama yang paling spesifik terlebih dahulu.
  if (n.contains('abon ikan')) return '';
  if (n.contains('peyek kepiting')) {
    return 'assets/foods/peyek_kepiting.jpg';
  }
  if (n.contains('kepiting lada hitam')) {
    return 'assets/foods/kepiting_lada_hitam.jpg';
  }
  if (n.contains('amplang')) {
    return 'assets/foods/amplang_ikan.jpg';
  }
  if (n.contains('kerupuk ikan')) return '';
  if (n.contains('ikan bakar rica')) {
    return 'assets/foods/ikan_bakar_rica.jpg';
  }
  if (n.contains('ikan')) return '';
  if (n.contains('udang saus mentega')) {
    return 'assets/foods/udang_mentega.jpg';
  }
  if (n.contains('udang')) return '';
  if (n.contains('cumi goreng')) {
    return 'assets/foods/cumi_goreng.jpg';
  }
  if (n.contains('cumi')) return '';
  if (n.contains('kepiting')) return '';
  if (n.contains('kerang')) return '';

  // Bakso dan mi
  if (n.contains('bakso granat')) {
    return 'assets/foods/bakso_granat.jpg';
  }
  if (n.contains('bakso')) return '';
  if (n.contains('mie pangsit')) {
    return 'assets/foods/mie_pangsit_ayam.jpg';
  }
  if (n.contains('mie ayam')) {
    return 'assets/foods/mie_ayam_bakso.jpg';
  }
  if (n.contains('mie yamin')) {
    return 'assets/foods/mie_yamin.jpg';
  }
  if (n.contains('mie') || n.contains('kwetiau') || n.contains('bihun'))
    return '';

  // Soto dan makanan berkuah
  if (n.contains('soto banjar ketupat')) {
    return 'assets/foods/soto_banjar_ketupat.jpg';
  }
  if (n.contains('soto banjar')) {
    return 'assets/foods/soto_banjar_ayam.jpg';
  }
  if (n.contains('coto makassar')) {
    return 'assets/foods/coto_makassar.jpg';
  }
  if (n.contains('soto') || n.contains('sop') || n.contains('rawon')) return '';

  // Nasi dan makanan berat
  if (n.contains('nasi kuning haruan')) {
    return 'assets/foods/nasi_kuning_haruan.jpg';
  }
  if (n.contains('nasi kuning')) {
    return 'assets/foods/nasi_kuning_komplit.jpg';
  }
  if (n.contains('nasi goreng')) {
    return 'assets/foods/nasi_goreng.jpg';
  }
  if (n.contains('ayam lalapan')) {
    return 'assets/foods/ayam_lalapan.jpg';
  }
  if (n.contains('lele goreng')) {
    return 'assets/foods/lele_goreng.jpg';
  }
  if (n.contains('lontong sayur')) {
    return 'assets/foods/lontong_sayur.jpg';
  }
  if (n.contains('ayam') ||
      n.contains('bebek') ||
      n.contains('rendang') ||
      n.contains('iga') ||
      n.contains('nasi') ||
      n.contains('lontong') ||
      n.contains('ketupat') ||
      n.contains('gado-gado') ||
      n.contains('ketoprak'))
    return '';

  // Jajanan
  if (n.contains('pisang gapit')) {
    return 'assets/foods/pisang_gapit.jpg';
  }
  if (n.contains('mantau goreng')) {
    return 'assets/foods/mantau_goreng.jpg';
  }
  if (n.contains('roti bakar srikaya') || n.contains('roti srikaya')) {
    return 'assets/foods/roti_bakar_srikaya.jpg';
  }
  if (n.contains('pisang') ||
      n.contains('singkong') ||
      n.contains('ubi') ||
      n.contains('roti') ||
      n.contains('tahu') ||
      n.contains('tempe') ||
      n.contains('risoles') ||
      n.contains('pastel') ||
      n.contains('lumpia') ||
      n.contains('cireng') ||
      n.contains('pempek') ||
      n.contains('sosis') ||
      n.contains('kentang') ||
      n.contains('martabak') ||
      n.contains('terang bulan') ||
      n.contains('siomay') ||
      n.contains('kuku macan') ||
      n.contains('keripik') ||
      n.contains('stik rumput laut'))
    return '';

  // Kue dan roti
  if (n.contains('donat') ||
      n.contains('brownies') ||
      n.contains('bolu') ||
      n.contains('kue') ||
      n.contains('klepon') ||
      n.contains('onde-onde'))
    return '';

  // Minuman dan dessert
  if (n.contains('es kacang merah')) {
    return 'assets/foods/es_kacang_merah.jpg';
  }
  if (n.contains('es teh lemon')) {
    return 'assets/foods/es_teh_lemon.jpg';
  }
  if (n.contains('teh') ||
      n.contains('jeruk') ||
      n.contains('jus') ||
      n.contains('kopi') ||
      n.contains('cokelat') ||
      n.contains('es ') ||
      n.contains('puding') ||
      n.contains('salad') ||
      n.contains('dessert') ||
      n.contains('sop buah'))
    return '';

  // Produk UMKM yang belum memiliki foto khusus.
  return '';
}

List<FoodItem> _buildAdditionalFoods() {
  const data = [
    // SEAFOOD
    'Ikan Bakar Rica|Seafood|45000',
    'Ikan Goreng Sambal Dabu|Seafood|38000',
    'Ikan Goreng Asam Manis|Seafood|42000',
    'Udang Saus Padang|Seafood|55000',
    'Udang Goreng Tepung|Seafood|40000',
    'Cumi Saus Tiram|Seafood|48000',
    'Cumi Asam Manis|Seafood|45000',
    'Kerang Saus Padang|Seafood|40000',
    'Kerang Rebus|Seafood|35000',
    'Kepiting Saus Tiram|Seafood|95000',
    'Kepiting Asam Manis|Seafood|95000',
    'Ikan Bandeng Bakar|Seafood|40000',
    'Ikan Patin Bakar|Seafood|42000',
    'Ikan Kakap Goreng|Seafood|55000',
    'Sup Ikan Kuah Kuning|Seafood|40000',

    // MAKANAN BERAT
    'Nasi Campur|Makanan Berat|25000',
    'Nasi Ayam Geprek|Makanan Berat|22000',
    'Nasi Bebek Goreng|Makanan Berat|35000',
    'Nasi Pecel|Makanan Berat|20000',
    'Nasi Uduk Komplit|Makanan Berat|22000',
    'Nasi Liwet|Makanan Berat|25000',
    'Nasi Goreng Seafood|Makanan Berat|30000',
    'Nasi Goreng Kampung|Makanan Berat|22000',
    'Nasi Goreng Spesial|Makanan Berat|28000',
    'Nasi Bakar Ayam|Makanan Berat|25000',
    'Nasi Bakar Tongkol|Makanan Berat|25000',
    'Ayam Bakar Madu|Makanan Berat|28000',
    'Ayam Penyet|Makanan Berat|25000',
    'Ayam Woku|Makanan Berat|30000',
    'Ayam Rica-Rica|Makanan Berat|28000',
    'Rendang Daging|Makanan Berat|35000',
    'Sop Iga Sapi|Makanan Berat|45000',
    'Rawon Daging|Makanan Berat|30000',
    'Gado-Gado|Makanan Berat|20000',
    'Ketoprak|Makanan Berat|20000',

    // BAKSO DAN MIE
    'Bakso Urat|Bakso & Mie|25000',
    'Bakso Beranak|Bakso & Mie|35000',
    'Bakso Mercon|Bakso & Mie|30000',
    'Bakso Telur|Bakso & Mie|25000',
    'Bakso Kuah Pedas|Bakso & Mie|28000',
    'Mie Goreng Jawa|Bakso & Mie|22000',
    'Mie Goreng Seafood|Bakso & Mie|30000',
    'Mie Kuah Spesial|Bakso & Mie|25000',
    'Mie Ayam Ceker|Bakso & Mie|25000',
    'Mie Ayam Pangsit|Bakso & Mie|25000',
    'Kwetiau Goreng|Bakso & Mie|28000',
    'Kwetiau Siram|Bakso & Mie|30000',
    'Bihun Goreng|Bakso & Mie|22000',
    'Sop Buntut|Bakso & Mie|45000',
    'Soto Ayam|Kuliner Banjar|25000',

    // JAJANAN
    'Pisang Goreng|Jajanan|15000',
    'Pisang Goreng Keju|Jajanan|18000',
    'Pisang Gapit Original|Jajanan|15000',
    'Singkong Goreng|Jajanan|12000',
    'Ubi Goreng|Jajanan|12000',
    'Tahu Crispy|Jajanan|12000',
    'Tempe Mendoan|Jajanan|15000',
    'Risoles Mayo|Jajanan|15000',
    'Pastel Sayur|Jajanan|10000',
    'Lumpia Goreng|Jajanan|12000',
    'Cireng Bumbu Rujak|Jajanan|15000',
    'Pempek Kapal Selam|Jajanan|25000',
    'Pempek Lenjer|Jajanan|18000',
    'Sosis Bakar|Jajanan|15000',
    'Kentang Goreng|Jajanan|18000',
    'Tahu Bakso|Jajanan|15000',
    'Martabak Telur|Jajanan|25000',
    'Terang Bulan Cokelat|Jajanan|25000',
    'Roti Maryam|Jajanan|15000',
    'Siomay Bandung|Jajanan|20000',

    // KUE DAN ROTI
    'Roti Pisang|Kue & Roti|12000',
    'Roti Srikaya|Kue & Roti|15000',
    'Donat Gula|Kue & Roti|10000',
    'Donat Cokelat|Kue & Roti|12000',
    'Brownies Cokelat|Kue & Roti|25000',
    'Bolu Pandan|Kue & Roti|20000',
    'Bolu Pisang|Kue & Roti|22000',
    'Kue Lumpur|Kue & Roti|10000',
    'Klepon|Kue & Roti|10000',
    'Onde-Onde|Kue & Roti|10000',

    // MINUMAN DAN DESSERT
    'Es Pisang Ijo|Dessert|18000',
    'Es Teler|Dessert|18000',
    'Es Cendol|Dessert|15000',
    'Es Campur|Dessert|18000',
    'Puding Cokelat|Dessert|12000',
    'Salad Buah|Dessert|20000',
    'Sop Buah|Dessert|18000',
    'Es Krim Buah|Dessert|15000',
    'Jus Alpukat|Minuman|18000',
    'Jus Mangga|Minuman|15000',
    'Jus Buah Naga|Minuman|15000',
    'Es Jeruk|Minuman|12000',
    'Es Kopi Susu|Minuman|18000',
    'Kopi Susu Aren|Minuman|18000',
    'Es Cokelat|Minuman|15000',

    // OLEH-OLEH DAN PRODUK UMKM
    'Amplang Tenggiri Kemasan|Oleh-oleh|30000',
    'Amplang Pipih|Oleh-oleh|25000',
    'Kuku Macan|Oleh-oleh|25000',
    'Abon Ikan|Produk UMKM|35000',
    'Sambal Kepiting Kemasan|Produk UMKM|30000',
    'Sambal Ikan Asin|Produk UMKM|25000',
    'Ikan Asin Kemasan|Produk UMKM|30000',
    'Peyek Kepiting Kemasan|Oleh-oleh|30000',
    'Kerupuk Ikan|Oleh-oleh|20000',
    'Stik Rumput Laut|Produk UMKM|20000',
    'Frozen Dimsum|Produk UMKM|30000',
    'Frozen Pempek|Produk UMKM|35000',
    'Sambal Bawang UMKM|Produk UMKM|20000',
    'Keripik Pisang|Produk UMKM|18000',
    'Keripik Singkong|Produk UMKM|18000',
  ];

  return data.map((item) {
    final parts = item.split('|');
    final name = parts[0];
    final category = parts[1];
    final price = int.parse(parts[2]);

    final image = _foodImageFor(name, category);

    return FoodItem(
      name: name,
      seller: 'Penjual UMKM lokal Balikpapan',
      price:
          'Rp${price.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.')}',
      rating: '-',
      image: image,
      category: category,
      address: 'Balikpapan, Kalimantan Timur',
      description:
          '$name merupakan pilihan dalam kategori $category. Komposisi, ukuran porsi, dan ketersediaan mengikuti informasi dari penjual yang menyediakan menu.',
    );
  }).toList();
}

// ==========================================
// BERANDA
// ==========================================

class _FoodOrnament extends StatelessWidget {
  final String text;
  final double size;
  const _FoodOrnament({required this.text, required this.size});
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Opacity(
      opacity: 0.16,
      child: Container(
        width: size + 22,
        height: size + 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFD8ECFA),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text, style: TextStyle(fontSize: size)),
      ),
    ),
  );
}

class HomePage extends StatefulWidget {
  final String userName;
  final String username;
  final Future<void> Function() onLogout;

  const HomePage({
    super.key,
    required this.userName,
    required this.username,
    required this.onLogout,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedCategory = 0;
  int selectedMenu = 0;
  String searchText = '';
  String orderSearchText = '';
  final TextEditingController searchController = TextEditingController();

  final List<String> categories = [
    'Semua',
    'Seafood',
    'Kuliner Makassar',
    'Kuliner Banjar',
    'Sarapan',
    'Bakso & Mie',
    'Ayam & Lalapan',
    'Jajanan',
    'Oleh-oleh',
    'Minuman',
    'Makanan Berat',
    'Kue & Roti',
    'Dessert',
    'Produk UMKM',
  ];

  final List<String> categoryIcons = [
    '🍽️',
    '🐟',
    '🥘',
    '🍜',
    '🍛',
    '🍲',
    '🍗',
    '🍡',
    '🎁',
    '🥤',
    '🍱',
    '🥐',
    '🍰',
    '🛍️',
  ];

  final List<FoodItem> cart = [];
  final List<Map<String, String>> orders = [];
  final List<FoodItem> favorites = [];
  String selectedAvatar = 'male';
  late String profileName;
  String savedAddress = 'Gunung Malang, Balikpapan, Kalimantan Timur';
  String selectedArea = 'Gunung Malang';
  String deliveryMethod = 'Reguler';
  String foodNote = '';
  double? currentLatitude;
  double? currentLongitude;
  int promoIndex = 0;
  late final PageController promoController;
  Timer? promoTimer;

  @override
  void initState() {
    super.initState();
    promoController = PageController();
    profileName = widget.userName;
    _loadProfileSettings();
    _loadFavorites();
    _loadAvatar();
    _loadOrders();
    promoTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !promoController.hasClients) return;
      final next = (promoIndex + 1) % 5;
      promoController.animateToPage(
        next,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  Future<void> _loadProfileSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      profileName = prefs.getString('profileName') ?? widget.userName;
      savedAddress =
          prefs.getString('profileAddress') ??
          'Gunung Malang, Balikpapan, Kalimantan Timur';
    });
  }

  Future<void> _editProfileName() async {
    final controller = TextEditingController(text: profileName);
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ubah Nama Profil'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 35,
          decoration: const InputDecoration(
            labelText: 'Nama yang ditampilkan',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || value.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profileName', value);
    if (mounted) setState(() => profileName = value);
  }

  Future<void> _editAddress() async {
    final controller = TextEditingController(text: savedAddress);
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Alamat Pengantaran'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Nama jalan, nomor rumah, RT/RW, kecamatan',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || value.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profileAddress', value);
    if (mounted) setState(() => savedAddress = value);
  }

  void _toggleFavorite(FoodItem food) {
    setState(() {
      if (favorites.contains(food)) {
        favorites.remove(food);
      } else {
        favorites.add(food);
      }
    });
    _saveFavorites();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          favorites.contains(food)
              ? '${food.name} ditambahkan ke favorit.'
              : '${food.name} dihapus dari favorit.',
        ),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _showFavorites() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SizedBox(
          height: MediaQuery.of(context).size.height * .72,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'Favorit Saya',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: darkBlue,
                  ),
                ),
              ),
              Expanded(
                child: favorites.isEmpty
                    ? const Center(
                        child: Text(
                          'Belum ada makanan favorit. Tekan ikon hati pada menu makanan.',
                        ),
                      )
                    : ListView.builder(
                        itemCount: favorites.length,
                        itemBuilder: (context, index) {
                          final food = favorites[index];
                          return ListTile(
                            leading: FoodPhoto(
                              url: food.image,
                              foodName: food.name,
                              category: food.category,
                              height: 48,
                              width: 48,
                              radius: 12,
                            ),
                            title: Text(food.name),
                            subtitle: Text(food.seller),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.favorite,
                                color: Colors.red,
                              ),
                              onPressed: () {
                                setState(() => favorites.remove(food));
                                _saveFavorites();
                                setSheetState(() {});
                              },
                            ),
                            onTap: () {
                              Navigator.pop(sheetContext);
                              _showFoodDetail(food);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('favoriteFoods') ?? <String>[];
    if (!mounted) return;
    setState(() {
      favorites.addAll(
        foods.where((food) => saved.contains('${food.name}|${food.seller}')),
      );
    });
  }

  Future<void> _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'favoriteFoods',
      favorites.map((food) => '${food.name}|${food.seller}').toList(),
    );
  }

  Future<void> _loadAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => selectedAvatar = prefs.getString('profileAvatar') ?? 'male');
  }

  Future<void> _loadOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('orderHistory');

    if (saved == null || !mounted) return;

    try {
      final decoded = jsonDecode(saved) as List<dynamic>;

      final allOrders = decoded.map((item) {
        return Map<String, String>.from(item as Map);
      }).toList();

      // Hanya tampilkan pesanan yang memiliki username
      // sesuai dengan akun yang sedang login.
      // Pesanan lama tanpa username tetap tersimpan.
      final myOrders = allOrders
          .where((order) => order['username'] == widget.username)
          .toList();

      if (!mounted) return;

      setState(() {
        orders
          ..clear()
          ..addAll(myOrders);
      });
    } catch (e) {
      debugPrint('Gagal memuat riwayat pesanan: $e');
    }
  }

  Future<void> _saveOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('orderHistory');

    List<Map<String, String>> allOrders = [];

    if (saved != null) {
      try {
        final decoded = jsonDecode(saved) as List<dynamic>;
        allOrders = decoded.map((item) {
          return Map<String, String>.from(item as Map);
        }).toList();
      } catch (e) {
        debugPrint('Gagal membaca pesanan sebelumnya: $e');
      }
    }

    // Hanya perbarui pesanan milik akun yang sedang login.
    allOrders.removeWhere((order) => order['username'] == widget.username);

    allOrders.addAll(orders);

    await prefs.setString('orderHistory', jsonEncode(allOrders));
  }

  Future<void> _chooseAvatar() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Pilih Avatar',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: darkBlue,
              ),
            ),
            const SizedBox(height: 6),
            const Text('Pilih karakter untuk foto profil kamu.'),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _avatarChoice(
                    sheetContext,
                    'male',
                    'Cowok',
                    const Color(0xFFE3F2FD),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _avatarChoice(
                    sheetContext,
                    'female',
                    'Cewek',
                    const Color(0xFFFFE8F0),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (choice != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('profileAvatar', choice);
      if (mounted) setState(() => selectedAvatar = choice);
    }
  }

  Widget _avatarChoice(
    BuildContext sheetContext,
    String value,
    String label,
    Color color,
  ) {
    final selected = selectedAvatar == value;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => Navigator.pop(sheetContext, value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? skyBlue : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            _profileAvatar(value, radius: 44),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: darkBlue,
              ),
            ),
            if (selected)
              const Padding(
                padding: EdgeInsets.only(top: 5),
                child: Icon(Icons.check_circle, color: skyBlue, size: 18),
              ),
          ],
        ),
      ),
    );
  }

  Widget _profileAvatar(String value, {double radius = 39}) {
    final isMale = value == 'male';
    return CircleAvatar(
      radius: radius,
      backgroundColor: isMale
          ? const Color(0xFFDCEEFF)
          : const Color(0xFFFFE3ED),
      child: Icon(
        isMale ? Icons.face_6 : Icons.face_3,
        size: radius * 1.35,
        color: isMale ? const Color(0xFF245B91) : const Color(0xFFAD5578),
      ),
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    promoTimer?.cancel();
    promoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredFoods = foods.where((food) {
      final categoryMatch =
          selectedCategory == 0 ||
          food.category == categories[selectedCategory];

      final searchMatch =
          food.name.toLowerCase().contains(searchText.toLowerCase()) ||
          food.seller.toLowerCase().contains(searchText.toLowerCase());

      return categoryMatch && searchMatch;
    }).toList();

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: Color(0xFFF4F9FE))),
          const Positioned(
            top: 34,
            right: 18,
            child: _FoodOrnament(text: '🥑', size: 38),
          ),
          const Positioned(
            top: 250,
            left: 8,
            child: _FoodOrnament(text: '🍋', size: 30),
          ),
          const Positioned(
            bottom: 145,
            right: 8,
            child: _FoodOrnament(text: '🍓', size: 34),
          ),
          const Positioned(
            bottom: 300,
            left: 18,
            child: _FoodOrnament(text: '🥕', size: 27),
          ),
          SafeArea(
            child: IndexedStack(
              index: selectedMenu,
              children: [
                _buildHome(filteredFoods),
                _buildExplore(filteredFoods),
                _buildCart(),
                _buildOrders(),
                _buildProfile(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedMenu,
        backgroundColor: Colors.white,
        indicatorColor: lightBlue,
        onDestinationSelected: (index) {
          setState(() {
            selectedMenu = index;
          });
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          const NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Jelajah',
          ),
          NavigationDestination(
            icon: Container(
              width: 48,
              height: 38,
              decoration: BoxDecoration(
                color: skyBlue,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: skyBlue.withOpacity(0.25),
                    blurRadius: 7,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.shopping_bag_outlined,
                color: Colors.white,
                size: 23,
              ),
            ),
            selectedIcon: Container(
              width: 48,
              height: 38,
              decoration: BoxDecoration(
                color: darkBlue,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.shopping_bag,
                color: Colors.white,
                size: 23,
              ),
            ),
            label: 'Order',
          ),
          const NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Pesanan',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget _buildHome(List<FoodItem> items) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          _buildSearch(),
          _buildBanner(),
          _buildBalikpapanSpotlight(),
          _buildPopularSearches(),
          _buildCategories(),
          _buildRecommendations(items),
          _buildLocalMessage(),
          const SizedBox(height: 25),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF65C3FF), Color(0xFF168BE0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.restaurant_menu,
                  color: skyBlue,
                  size: 27,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'PapanRasa',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              const Icon(Icons.location_on, color: Colors.white),
              const Text('Balikpapan', style: TextStyle(color: Colors.white)),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            'Halo, $profileName! 👋',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Yuk, temukan makanan favoritmu hari ini!',
            style: TextStyle(color: Colors.white, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: TextField(
        controller: searchController,
        onChanged: (value) {
          setState(() => searchText = value);
        },
        decoration: InputDecoration(
          hintText: 'Cari makanan atau UMKM...',
          prefixIcon: const Icon(Icons.search, color: skyBlue),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildBanner() {
    final promos = [
      {
        'tag': 'PROMO SPESIAL',
        'title': 'Diskon 20%\nMakanan Favorit',
        'desc': 'Pakai kode RASALEZAT saat checkout',
        'code': 'RASALEZAT',
        'emoji': '🍱',
        'c1': 0xFFEF6C35,
        'c2': 0xFFFFB45C,
      },
      {
        'tag': 'ONGKIR LEBIH HEMAT',
        'title': 'Gratis Ongkir\nhingga Rp10.000',
        'desc': 'Untuk pesanan pilihan di Balikpapan',
        'code': 'HEMATONGKIR',
        'emoji': '🛵',
        'c1': 0xFF168BE0,
        'c2': 0xFF65C3FF,
      },
      {
        'tag': 'WAKTUNYA NGEMIL',
        'title': 'Promo Jajanan\nMulai Rp15 Ribuan',
        'desc': 'Temukan camilan favoritmu hari ini',
        'code': 'JAJANHEMAT',
        'emoji': '🍢',
        'c1': 0xFF7B4BC4,
        'c2': 0xFFB18AE8,
      },
      {
        'tag': 'PROMO SARAPAN',
        'title': 'Diskon 15%\nMenu Sarapan',
        'desc': 'Nikmati pilihan sarapan sebelum beraktivitas',
        'code': 'SARAPANHEMAT',
        'emoji': '🍳',
        'c1': 0xFF00897B,
        'c2': 0xFF55C7A8,
      },
      {
        'tag': 'PROMO PENGGUNA',
        'title': 'Diskon 10%\nPesanan Pilihan',
        'desc': 'Lebih hemat saat menjelajah kuliner lokal',
        'code': 'PAPANHEMAT',
        'emoji': '🎉',
        'c1': 0xFFCB3D72,
        'c2': 0xFFFF8AA9,
      },
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 15, 18, 0),
      child: Column(
        children: [
          SizedBox(
            height: 166,
            child: PageView.builder(
              controller: promoController,
              itemCount: promos.length,
              onPageChanged: (index) => setState(() => promoIndex = index),
              itemBuilder: (context, index) {
                final promo = promos[index];
                return Container(
                  margin: const EdgeInsets.only(right: 2),
                  padding: const EdgeInsets.fromLTRB(18, 15, 12, 14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(promo['c1'] as int),
                        Color(promo['c2'] as int),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: Color(promo['c1'] as int).withOpacity(.18),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(.22),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                promo['tag'] as String,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 9,
                                  letterSpacing: .5,
                                ),
                              ),
                            ),
                            const SizedBox(height: 9),
                            Text(
                              promo['title'] as String,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                height: 1.12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              promo['desc'] as String,
                              maxLines: 2,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Kode: ${promo['code']}',
                                style: TextStyle(
                                  color: Color(promo['c1'] as int),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 104,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 92,
                              height: 92,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(.18),
                                shape: BoxShape.circle,
                              ),
                            ),
                            Text(
                              promo['emoji'] as String,
                              style: const TextStyle(fontSize: 68),
                            ),
                            const Positioned(
                              right: 0,
                              top: 7,
                              child: Text('✨', style: TextStyle(fontSize: 20)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 9),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              promos.length,
              (index) => AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: promoIndex == index ? 19 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: promoIndex == index
                      ? skyBlue
                      : const Color(0xFFD5E5F1),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Penawaran spesial untuk pecinta kuliner lokal',
              style: TextStyle(color: Colors.black38, fontSize: 9),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalikpapanSpotlight() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            colors: [Color(0xFF123B70), Color(0xFF167FC2)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: skyBlue.withOpacity(.18),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_city, color: Colors.white, size: 23),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Jelajahi Balikpapan',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'KOTA MINYAK',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            const Text(
              'Kenali kekayaan kuliner, hasil laut, dan produk UMKM '
              'yang menjadi bagian dari cerita Kota Balikpapan.',
              style: TextStyle(color: Colors.white, fontSize: 12, height: 1.5),
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                _localHighlight(
                  '🦀',
                  'Hasil Laut',
                  'Kenali kekayaan hasil laut Balikpapan, mulai dari '
                      'ikan segar, udang, kepiting, hingga aneka olahan seafood.',
                  [
                    'Ikan laut dan ikan bakar',
                    'Kepiting dan aneka olahannya',
                    'Udang dan cumi',
                    'Aneka hidangan seafood',
                  ],
                ),
                const SizedBox(width: 8),
                _localHighlight(
                  '🍜',
                  'Kuliner Lokal',
                  'Jelajahi ragam makanan yang dapat ditemukan di '
                      'Balikpapan dan sekitarnya, dari makanan berat '
                      'hingga camilan tradisional.',
                  [
                    'Mantau',
                    'Kepiting olahan khas pesisir',
                    'Nasi kuning',
                    'Aneka makanan lokal',
                  ],
                ),
                const SizedBox(width: 8),
                _localHighlight(
                  '🎁',
                  'Oleh-oleh',
                  'Temukan produk makanan lokal yang cocok dijadikan '
                      'buah tangan untuk keluarga dan teman.',
                  ['Amplang', 'Kuku macan', 'Olahan ikan', 'Produk UMKM lokal'],
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Center(
              child: Text(
                'Ketuk salah satu kategori untuk mengenal lebih dekat',
                style: TextStyle(color: Colors.white70, fontSize: 10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPopularSearches() {
    final popularSearches = [
      {'name': 'Amplang', 'emoji': '🐟'},
      {'name': 'Mantau', 'emoji': '🥟'},
      {'name': 'Kepiting', 'emoji': '🦀'},
      {'name': 'Pisang Gapit', 'emoji': '🍌'},
      {'name': 'Nasi Kuning', 'emoji': '🍛'},
      {'name': 'Seafood', 'emoji': '🦐'},
      {'name': 'Bakso', 'emoji': '🍲'},
      {'name': 'Soto Banjar', 'emoji': '🍜'},
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sering Dicari di Balikpapan',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: darkBlue,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Yuk, coba berbagai makanan khas dan favorit lokal.',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 14),

          SizedBox(
            height: 218,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: popularSearches.map((item) {
                final keyword = item['name']!.toLowerCase();

                FoodItem? food;

                for (final candidate in foods) {
                  if (candidate.name.toLowerCase().contains(keyword) ||
                      candidate.category.toLowerCase().contains(keyword)) {
                    food = candidate;
                    break;
                  }
                }

                if (food == null) {
                  return const SizedBox.shrink();
                }

                return GestureDetector(
                  onTap: () => _showFoodDetail(food!),
                  child: Container(
                    width: 158,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(color: const Color(0xFFE5EFF7)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.withValues(alpha: 0.06),
                          blurRadius: 9,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(17),
                              ),
                              child: FoodPhoto(
                                url: food!.image,
                                foodName: food.name,
                                category: food.category,
                                height: 112,
                                width: 158,
                                radius: 0,
                              ),
                            ),
                            Positioned(
                              top: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.95),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Text(
                                  item['emoji']!,
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            ),
                            Positioned(
                              right: 7,
                              bottom: 7,
                              child: SizedBox(
                                width: 34,
                                height: 34,
                                child: FilledButton(
                                  onPressed: () {
                                    setState(() {
                                      cart.add(food!);
                                    });

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          '${food!.name} ditambahkan ke Order.',
                                        ),
                                        duration: const Duration(seconds: 1),
                                      ),
                                    );
                                  },
                                  style: FilledButton.styleFrom(
                                    backgroundColor: skyBlue,
                                    foregroundColor: Colors.white,
                                    padding: EdgeInsets.zero,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                  ),
                                  child: const Icon(Icons.add, size: 21),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 9, 10, 5),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                food.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: darkBlue,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                food.seller,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.black54,
                                  fontSize: 10,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                food.price,
                                style: const TextStyle(
                                  color: skyBlue,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _localHighlight(
    String emoji,
    String label,
    String description,
    List<String> items,
  ) {
    return Expanded(
      child: Material(
        color: Colors.white.withOpacity(.13),
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => JelajahiBalikpapanPage(initialCategory: label),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            child: Column(
              children: [
                Text(emoji, style: const TextStyle(fontSize: 25)),
                const SizedBox(height: 6),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                const Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.white70,
                  size: 11,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategories() {
    return Padding(
      padding: const EdgeInsets.only(left: 20, top: 25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kategori Makanan',
            style: TextStyle(
              color: darkBlue,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 15),
          SizedBox(
            height: 105,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final selected = selectedCategory == index;

                return GestureDetector(
                  onTap: () {
                    setState(() => selectedCategory = index);
                  },
                  child: Container(
                    width: 85,
                    margin: const EdgeInsets.only(right: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: selected ? lightBlue : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected ? skyBlue : Colors.transparent,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          categoryIcons[index],
                          style: const TextStyle(fontSize: 29),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          categories[index],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: selected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: darkBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendations(List<FoodItem> items) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 25, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Rekomendasi Untukmu',
            style: TextStyle(
              color: darkBlue,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 15),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('Makanan tidak ditemukan.'),
            )
          else
            SizedBox(
              height: 210,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                itemBuilder: (context, index) {
                  return _buildFoodCard(items[index]);
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFoodCard(FoodItem food) {
    return GestureDetector(
      onTap: () => _showFoodDetail(food),
      child: Container(
        width: 170,
        margin: const EdgeInsets.only(right: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(17),
          boxShadow: [
            BoxShadow(
              color: Colors.blue.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 95,
              width: double.infinity,
              decoration: const BoxDecoration(
                color: lightBlue,
                borderRadius: BorderRadius.vertical(top: Radius.circular(17)),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: FoodPhoto(
                      url: food.image,
                      foodName: food.name,
                      category: food.category,
                      height: 95,
                      radius: 17,
                    ),
                  ),
                  Positioned(
                    right: 7,
                    top: 7,
                    child: InkWell(
                      onTap: () => _toggleFavorite(food),
                      child: CircleAvatar(
                        radius: 15,
                        backgroundColor: Colors.white,
                        child: Icon(
                          favorites.contains(food)
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: Colors.redAccent,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    food.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: darkBlue,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    food.seller,
                    style: const TextStyle(color: Colors.grey, fontSize: 10),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(Icons.star, color: Colors.orange, size: 14),
                      const SizedBox(width: 3),
                      Text(food.rating, style: const TextStyle(fontSize: 11)),
                      const Spacer(),
                      Text(
                        food.price,
                        style: const TextStyle(
                          color: skyBlue,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFoodDetail(FoodItem food) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        maxChildSize: 0.96,
        minChildSize: 0.60,
        builder: (context, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: FoodPhoto(
                url: food.image,
                foodName: food.name,
                category: food.category,
                height: 225,
                width: double.infinity,
                radius: 20,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    food.name,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: darkBlue,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _toggleFavorite(food),
                  icon: Icon(
                    favorites.contains(food)
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: Colors.redAccent,
                  ),
                ),
              ],
            ),
            Text(
              food.category,
              style: const TextStyle(color: Colors.black54, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Text(
              food.price,
              style: const TextStyle(
                color: skyBlue,
                fontWeight: FontWeight.bold,
                fontSize: 21,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Tentang menu',
              style: TextStyle(
                color: darkBlue,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              food.description,
              style: const TextStyle(height: 1.5, color: Colors.black87),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _foodInfoChip(Icons.restaurant, 'Porsi: ${food.portion}'),
                _foodInfoChip(
                  Icons.local_fire_department,
                  'Pedas: ${food.spiceLevel}',
                ),
              ],
            ),
            const SizedBox(height: 14),
            _foodDetailRow('Komposisi', food.ingredients, Icons.ramen_dining),
            _foodDetailRow('Penjual', food.seller, Icons.storefront_outlined),
            _foodDetailRow(
              'Lokasi penjual',
              food.address,
              Icons.location_on_outlined,
            ),
            _foodDetailRow(
              'Jam operasional',
              food.operatingHours,
              Icons.access_time,
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: lightBlue,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'Harga, komposisi, dan ketersediaan dapat berubah mengikuti penjual. Pastikan kembali sebelum melakukan pemesanan.',
                style: TextStyle(fontSize: 11, color: darkBlue, height: 1.4),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                onPressed: () {
                  setState(() => cart.add(food));
                  Navigator.pop(sheetContext);
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Text('${food.name} ditambahkan ke keranjang.'),
                    ),
                  );
                },
                icon: const Icon(Icons.add_shopping_cart),
                label: const Text('Tambah ke Keranjang'),
                style: FilledButton.styleFrom(
                  backgroundColor: skyBlue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _foodInfoChip(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
    decoration: BoxDecoration(
      color: lightBlue,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: skyBlue),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 11, color: darkBlue)),
      ],
    ),
  );

  Widget _foodDetailRow(String title, String value, IconData icon) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: lightBlue,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: skyBlue, size: 19),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: darkBlue,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.black87,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _buildLocalMessage() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 25, 20, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: lightBlue,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        children: [
          Text('💙', style: TextStyle(fontSize: 35)),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dukung UMKM Lokal!',
                  style: TextStyle(
                    color: darkBlue,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Nikmati kuliner lokal dan bantu usaha kecil Balikpapan berkembang.',
                  style: TextStyle(color: darkBlue, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // HALAMAN JELAJAH
  // ==========================================

  Widget _buildExplore(List<FoodItem> items) {
    final localPlaces = <Map<String, String>>[
      {
        'name': 'Biru Laut Seafood Restaurant',
        'type': 'Seafood, kepiting, ikan dan udang',
        'area': 'Klandasan Ulu',
        'address': 'Jl. Jenderal Sudirman No.1, Klandasan Ulu, Balikpapan Kota, Kalimantan Timur',
        'icon': '🦀',
      },
      {
        'name': 'Paman Irsyad Soto Banjar Kampung Melayu',
        'type': 'Soto Banjar dan hidangan Banjar',
        'area': 'Sumber Rejo',
        'address': 'Jl. Sungai Ampal No.32 RT.54, Sumber Rejo, Balikpapan Tengah, Kalimantan Timur 76124',
        'icon': '🍜',
      },
      {
        'name': 'Nasi Kuning H Daud',
        'type': 'Nasi kuning dan lontong sayur',
        'area': 'Damai, Balikpapan Selatan',
        'address': 'Kawasan Damai, Balikpapan Selatan, Kota Balikpapan, Kalimantan Timur 76114',
        'icon': '🍛',
      },
      {
        'name': 'Bakso & Mie Pangsit Popeye',
        'type': 'Bakso, mie ayam dan mie pangsit',
        'area': 'Balikpapan Baru',
        'address': 'Ruko Sentra Eropa Blok AA3 No.19, Balikpapan Baru, Damai, Balikpapan Kota, Kalimantan Timur 76136',
        'icon': '🍲',
      },
      {
        'name': 'Mie Ayam Arjuno',
        'type': 'Mie ayam, yamin dan bakso',
        'area': 'Belakang Mall Balikpapan Baru',
        'address': 'Balikpapan Baru, Jl. Belakang Mall BB, Damai, Balikpapan Kota, Kalimantan Timur 76114',
        'icon': '🍜',
      },
      {
        'name': 'Ayam Lalapan Surabaya 86',
        'type': 'Ayam goreng, lele dan lalapan',
        'area': 'Gunung Bahagia',
        'address': 'Jl. Pipit II No.42, Gunung Bahagia, Balikpapan Selatan, Kalimantan Timur 76114',
        'icon': '🍗',
      },
      {
        'name': 'Kampoeng Timoer - Oleh Oleh Khas Balikpapan',
        'type': 'Amplang, peyek kepiting dan oleh-oleh',
        'area': 'Gunung Samarinda',
        'address': 'Jl. Tembus Strat II, Jl. Soekarno Hatta No.30, Gunung Samarinda, Balikpapan Utara, Kalimantan Timur 76125',
        'icon': '🎁',
      },
      {
        'name': 'Depot Miki',
        'type': 'Nasi kuning, bakpao dan menu sarapan',
        'area': 'Klandasan Ilir',
        'address': 'Jl. Jenderal Sudirman No.93, Klandasan Ilir, Balikpapan Kota, Kalimantan Timur',
        'icon': '🥟',
      },
      {
        'name': 'Kedai Kopi Nam Min',
        'type': 'Kopi, roti bakar srikaya dan camilan',
        'area': 'Pandan Sari',
        'address': 'Jl. Pandan Sari No.37, Balikpapan, Kalimantan Timur',
        'icon': '☕',
      },
    ];

    final visiblePlaces = localPlaces
        .where(
          (place) =>
              selectedArea == 'Semua Balikpapan' ||
              place['area']!.toLowerCase().contains(selectedArea.toLowerCase()),
        )
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
      children: [
        const Text('Cari tempat makan, menu khas, dan cerita kuliner lokal.'),
        const SizedBox(height: 16),

        // PENCARIAN MENU JELAJAH
        TextField(
          controller: searchController,
          onChanged: (value) {
            setState(() {
              searchText = value;
            });
          },
          decoration: InputDecoration(
            hintText: 'Cari makanan, minuman, atau UMKM...',
            prefixIcon: const Icon(Icons.search, color: skyBlue),
            suffixIcon: searchText.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      setState(() {
                        searchText = '';
                        searchController.clear();
                      });
                    },
                  )
                : null,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFE5EFF7)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFE5EFF7)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: skyBlue, width: 1.5),
            ),
          ),
        ),

        const SizedBox(height: 16),
        Card(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE5EFF7)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Jelajahi berdasarkan area',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: darkBlue,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedArea,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.location_on_outlined),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items:
                      [
                            'Gunung Malang',
                            'Gunung Sari',
                            'Klandasan',
                            'Damai',
                            'Balikpapan Baru',
                            'Sepinggan',
                            'Gunung Bahagia',
                            'Manggar',
                            'Kampung Baru',
                            'Semua Balikpapan',
                          ]
                          .map(
                            (a) => DropdownMenuItem(value: a, child: Text(a)),
                          )
                          .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => selectedArea = v);
                  },
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => _openGoogleMaps(
                      '$selectedArea, Balikpapan, Kalimantan Timur',
                    ),
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Lihat area di Google Maps'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0D75BD), Color(0xFF69BDF4)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            children: [
              Text('📍', style: TextStyle(fontSize: 34)),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Eksplorasi Kota Minyak',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Dari coto Makassar sampai seafood pesisir Balikpapan.',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Jelajahi berdasarkan kategori',
          style: TextStyle(
            fontSize: 17,
            color: darkBlue,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: categories
                .asMap()
                .entries
                .map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(entry.key == 0 ? 'Semua' : entry.value),
                      selected: selectedCategory == entry.key,
                      onSelected: (_) =>
                          setState(() => selectedCategory = entry.key),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Tempat kuliner yang dikenal di Balikpapan',
          style: TextStyle(
            fontSize: 17,
            color: darkBlue,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        if (visiblePlaces.isEmpty)
          Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              'Belum ada toko dengan alamat terverifikasi di area $selectedArea. Coba pilih area lain atau lihat peta untuk menjelajahi sekitar.',
            ),
          )
        else
          ...visiblePlaces.map(
            (place) => Card(
              color: Colors.white,
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 9),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Color(0xFFE5EFF7)),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: lightBlue,
                  child: Text(
                    place['icon']!,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
                title: Text(
                  place['name']!,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: darkBlue,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  '${place['type']}\n${place['area']}',
                  style: const TextStyle(fontSize: 11),
                ),
                isThreeLine: true,
                trailing: const Icon(Icons.place_outlined, color: skyBlue),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: Text(
                      place['name']!,
                      style: const TextStyle(
                        color: darkBlue,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(place['type']!),
                        const SizedBox(height: 12),
                        const Text(
                          'Alamat lokasi',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(place['address']!),
                        const SizedBox(height: 8),
                        const Text(
                          'Jam buka dan ketersediaan menu dapat berubah. Hubungi penjual untuk memastikan informasi terbaru.',
                          style: TextStyle(fontSize: 11, color: Colors.black54),
                        ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: const Text('Tutup'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Menu untuk dipesan',
              style: TextStyle(
                fontSize: 17,
                color: darkBlue,
                fontWeight: FontWeight.bold,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: lightBlue,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${items.length} menu',
                style: const TextStyle(
                  color: darkBlue,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              children: [
                Icon(Icons.search_off_rounded, size: 45, color: Colors.grey),
                SizedBox(height: 10),
                Text(
                  'Menu belum ditemukan',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: darkBlue,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Coba gunakan kata kunci atau kategori lainnya.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          )
        else
          ...items.map(
            (food) => Card(
              color: Colors.white,
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ListTile(
                onTap: () => _showFoodDetail(food),
                leading: FoodPhoto(
                  url: food.image,
                  foodName: food.name,
                  category: food.category,
                  height: 48,
                  width: 48,
                  radius: 12,
                ),
                title: Text(
                  food.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: darkBlue,
                  ),
                ),
                subtitle: Text(
                  '${food.seller}\n${food.address}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                isThreeLine: true,
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      food.price,
                      style: const TextStyle(
                        color: skyBlue,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _toggleFavorite(food),
                      icon: Icon(
                        favorites.contains(food)
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: Colors.redAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 12),
        const Text(
          'Harga, jam operasional, dan ketersediaan menu dapat berubah. Pastikan informasi terbaru kepada penjual.',
          style: TextStyle(color: Colors.black54, fontSize: 10),
        ),
      ],
    );
  }
  // ==========================================
  // HALAMAN ORDER
  // ==========================================

  Widget _buildOrder(List<FoodItem> items) {
    final orderItems = items.where((food) {
      final query = orderSearchText.toLowerCase().trim();

      return food.name.toLowerCase().contains(query) ||
          food.seller.toLowerCase().contains(query) ||
          food.category.toLowerCase().contains(query);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // HEADER
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 16, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Mau Makan Apa?',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                        color: darkBlue,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Temukan makanan favoritmu hari ini.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blueGrey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
              Badge(
                isLabelVisible: cart.isNotEmpty,
                label: Text('${cart.length}'),
                child: Container(
                  decoration: BoxDecoration(
                    color: lightBlue,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: IconButton(
                    onPressed: () {
                      setState(() => selectedMenu = 5);
                    },
                    icon: const Icon(
                      Icons.shopping_bag_outlined,
                      color: skyBlue,
                      size: 26,
                    ),
                    tooltip: 'Buka keranjang',
                  ),
                ),
              ),
            ],
          ),
        ),

        // BANNER
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF126EB1),
                  Color(0xFF2196E8),
                  Color(0xFF65C3FF),
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: skyBlue.withOpacity(0.20),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kuliner Lokal Balikpapan',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 7),
                      Text(
                        'Jelajahi cita rasa lokal dan pesan '
                        'menu favoritmu dengan mudah.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.restaurant, color: Colors.white, size: 52),
              ],
            ),
          ),
        ),

        const SizedBox(height: 18),

        // PENCARIAN KHUSUS ORDER
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFE2EDF6)),
              boxShadow: [
                BoxShadow(
                  color: Colors.blueGrey.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextField(
              onChanged: (value) {
                setState(() {
                  orderSearchText = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Cari makanan atau nama penjual...',
                hintStyle: const TextStyle(fontSize: 12, color: Colors.black38),
                prefixIcon: const Icon(Icons.search, color: skyBlue),
                suffixIcon: orderSearchText.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          setState(() {
                            orderSearchText = '';
                          });
                        },
                        icon: const Icon(Icons.close),
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ),
        ),

        const SizedBox(height: 19),

        // KATEGORI
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 18),
          child: Text(
            'Kategori Menu',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: darkBlue,
            ),
          ),
        ),

        const SizedBox(height: 10),

        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            children: categories.asMap().entries.map((entry) {
              final isSelected = selectedCategory == entry.key;

              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(entry.value),
                  selected: isSelected,
                  selectedColor: skyBlue,
                  backgroundColor: Colors.white,
                  showCheckmark: false,
                  side: BorderSide(
                    color: isSelected ? skyBlue : const Color(0xFFE2EDF6),
                  ),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : darkBlue,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    setState(() {
                      selectedCategory = entry.key;
                    });
                  },
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 17),

        // JUDUL DAFTAR MENU
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Rekomendasi Menu',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: darkBlue,
                ),
              ),
              Text(
                '${orderItems.length} menu',
                style: const TextStyle(
                  color: skyBlue,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        // DAFTAR MAKANAN
        Expanded(
          child: orderItems.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.search_off,
                        size: 60,
                        color: Colors.blueGrey.shade200,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Menu tidak ditemukan',
                        style: TextStyle(
                          color: darkBlue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Coba kata kunci atau kategori lainnya.',
                        style: TextStyle(color: Colors.black54, fontSize: 12),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  itemCount: orderItems.length,
                  itemBuilder: (context, index) {
                    final food = orderItems[index];

                    return Card(
                      color: Colors.white,
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: const BorderSide(color: Color(0xFFE5EFF7)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Row(
                          children: [
                            // FOTO MAKANAN
                            GestureDetector(
                              onTap: () => _showFoodDetail(food),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: FoodPhoto(
                                  url: food.image,
                                  foodName: food.name,
                                  category: food.category,
                                  height: 100,
                                  width: 100,
                                  radius: 14,
                                ),
                              ),
                            ),

                            const SizedBox(width: 12),

                            // INFORMASI MAKANAN
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _showFoodDetail(food),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: lightBlue,
                                        borderRadius: BorderRadius.circular(7),
                                      ),
                                      child: Text(
                                        food.category,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: darkBlue,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 7),

                                    Text(
                                      food.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: darkBlue,
                                      ),
                                    ),

                                    const SizedBox(height: 5),

                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.storefront_outlined,
                                          size: 13,
                                          color: Colors.black45,
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            food.seller,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 10,
                                              color: Colors.black54,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 8),

                                    Text(
                                      food.price,
                                      style: const TextStyle(
                                        color: skyBlue,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(width: 5),

                            // TOMBOL TAMBAH
                            SizedBox(
                              width: 40,
                              height: 40,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: skyBlue,
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () {
                                  setState(() {
                                    cart.add(food);
                                  });

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        '${food.name} ditambahkan '
                                        'ke keranjang.',
                                      ),
                                      duration: const Duration(seconds: 1),
                                    ),
                                  );
                                },
                                child: const Icon(Icons.add, size: 23),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ==========================================
  // HALAMAN KERANJANG
  // ==========================================

  int _priceValue(String price) =>
      int.tryParse(price.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  String _rupiah(int value) =>
      'Rp${value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')}';

  int get _cartTotal =>
      cart.fold(0, (sum, item) => sum + _priceValue(item.price));

  Widget _buildCart() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Text(
            'Order Saya',
            style: TextStyle(
              color: darkBlue,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Expanded(
          child: cart.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.shopping_cart_outlined,
                        size: 75,
                        color: skyBlue,
                      ),
                      SizedBox(height: 12),
                      Text('Order kamu masih kosong.'),
                      Text('Tambahkan makanan dari halaman Beranda.'),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: cart.length,
                  itemBuilder: (context, index) {
                    final food = cart[index];
                    return Card(
                      color: Colors.white,
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 9),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: Color(0xFFE7F0F7)),
                      ),
                      child: ListTile(
                        leading: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: lightBlue,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: FoodPhoto(
                            url: food.image,
                            foodName: food.name,
                            category: food.category,
                            height: 48,
                            width: 48,
                            radius: 12,
                          ),
                        ),
                        title: Text(
                          food.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: darkBlue,
                          ),
                        ),
                        subtitle: Text(
                          '${food.seller}\n${food.price}',
                          style: const TextStyle(height: 1.5, fontSize: 12),
                        ),
                        isThreeLine: true,
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                          onPressed: () => setState(() => cart.removeAt(index)),
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (cart.isNotEmpty)
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
              boxShadow: [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 12,
                  offset: Offset(0, -3),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total sementara',
                      style: TextStyle(color: Colors.black54),
                    ),
                    Text(
                      _rupiah(_cartTotal),
                      style: const TextStyle(
                        fontSize: 20,
                        color: darkBlue,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 49,
                  child: FilledButton.icon(
                    onPressed: _showCheckout,
                    icon: const Icon(Icons.shopping_bag_outlined),
                    label: const Text(
                      'Lanjut ke Checkout',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: skyBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _useCurrentLocation(
    TextEditingController controller,
    void Function(void Function()) setSheetState,
  ) async {
    try {
      bool enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Aktifkan layanan lokasi perangkat terlebih dahulu.',
              ),
            ),
          );
        return;
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied)
        permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Izin lokasi belum diberikan. Kamu tetap bisa mengisi alamat manual.',
              ),
            ),
          );
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      final coords =
          '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
      setSheetState(
        () => controller.text =
            'Lokasi saya ($coords), Balikpapan, Kalimantan Timur',
      );
      currentLatitude = position.latitude;
      currentLongitude = position.longitude;
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Titik lokasi berhasil diambil. Periksa kembali alamat pengantaran.',
            ),
          ),
        );
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Lokasi belum dapat diambil. Silakan isi alamat secara manual.',
            ),
          ),
        );
    }
  }

  Future<void> _openGoogleMaps(String address) async {
    final Uri uri;
    if (currentLatitude != null && currentLongitude != null) {
      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$currentLatitude,$currentLongitude',
      );
    } else {
      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(address)}',
      );
    }
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Google Maps tidak dapat dibuka.')),
      );
    }
  }

  // TITIK PERKIRAAN PUSAT WILAYAH BALIKPAPAN
  // Digunakan untuk simulasi jarak berdasarkan kecamatan.
  final Map<String, List<double>> areaCoordinates = {
    'Balikpapan Kota': [-1.2740, 116.8280],
    'Balikpapan Tengah': [-1.2450, 116.8390],
    'Balikpapan Selatan': [-1.2350, 116.8700],
    'Balikpapan Utara': [-1.1580, 116.8850],
    'Balikpapan Barat': [-1.2200, 116.7900],
    'Balikpapan Timur': [-1.2050, 116.9000],
    'Gunung Malang': [-1.2430, 116.8320],
  };

  List<double>? _coordinatesForAddress(String address) {
    final text = address.toLowerCase();

    if (text.contains('gunung malang')) {
      return areaCoordinates['Gunung Malang'];
    }

    if (text.contains('balikpapan utara')) {
      return areaCoordinates['Balikpapan Utara'];
    }
    if (text.contains('balikpapan selatan')) {
      return areaCoordinates['Balikpapan Selatan'];
    }
    if (text.contains('balikpapan barat')) {
      return areaCoordinates['Balikpapan Barat'];
    }
    if (text.contains('balikpapan timur')) {
      return areaCoordinates['Balikpapan Timur'];
    }
    if (text.contains('balikpapan tengah')) {
      return areaCoordinates['Balikpapan Tengah'];
    }
    if (text.contains('balikpapan kota')) {
      return areaCoordinates['Balikpapan Kota'];
    }

    if (text.contains('klandasan')) {
      return areaCoordinates['Balikpapan Kota'];
    }
    if (text.contains('sumber rejo') ||
        text.contains('sumber re jo') ||
        text.contains('karang rejo')) {
      return areaCoordinates['Balikpapan Tengah'];
    }
    if (text.contains('manggar') || text.contains('lamaru')) {
      return areaCoordinates['Balikpapan Timur'];
    }
    if (text.contains('gunung samarinda')) {
      return areaCoordinates['Balikpapan Utara'];
    }

    return null;
  }

  // Menghitung jarak garis lurus menggunakan Haversine.
  double _distanceKm(List<double> a, List<double> b) {
    const earthRadius = 6371.0;

    final lat1 = a[0] * math.pi / 180;
    final lat2 = b[0] * math.pi / 180;
    final deltaLat = (b[0] - a[0]) * math.pi / 180;
    final deltaLon = (b[1] - a[1]) * math.pi / 180;

    final h =
        math.pow(math.sin(deltaLat / 2), 2) +
        math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(deltaLon / 2), 2);

    return earthRadius * 2 * math.atan2(math.sqrt(h), math.sqrt(1 - h));
  }

  // Mengambil perkiraan jarak ke penjual terjauh di keranjang.
  double _estimateDeliveryDistanceKm(String address) {
    final userCoordinates =
        address.toLowerCase().contains('lokasi saya') &&
            currentLatitude != null &&
            currentLongitude != null
        ? [currentLatitude!, currentLongitude!]
        : _coordinatesForAddress(address) ??
              _coordinatesForAddress(savedAddress) ??
              areaCoordinates['Balikpapan Kota']!;

    double farthestDistance = 0;

    for (final food in cart) {
      final sellerCoordinates = _coordinatesForAddress(food.address);

      // Jika lokasi penjual belum diketahui,
      // gunakan perkiraan sementara 5 km.
      final distance = sellerCoordinates == null
          ? 5.0
          : _distanceKm(userCoordinates, sellerCoordinates);

      if (distance > farthestDistance) {
        farthestDistance = distance;
      }
    }

    return farthestDistance;
  }

  // Perhitungan ongkir sesuai metode pengiriman.
  int _calculateShippingFee(String method, String address) {
    if (method == 'Ambil sendiri') return 0;

    final distance = _estimateDeliveryDistanceKm(address);
    final km = distance.ceil() < 1 ? 1 : distance.ceil();

    if (method == 'Express') {
      return 8000 + (km * 2500);
    }

    return 4000 + (km * 1500);
  }

  void _showCheckout() {
    if (cart.isEmpty) return;

    final receiverNameController = TextEditingController(text: profileName);
    final receiverPhoneController = TextEditingController();
    final addressController = TextEditingController(text: savedAddress);
    final voucherController = TextEditingController();
    String payment = 'QRIS';
    String voucherMessage = '';
    int discount = 0;
    bool freeShippingVoucher = false;
    int shippingFee = _calculateShippingFee(deliveryMethod, savedAddress);
    final subtotal = _cartTotal;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            20 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.black12,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 17),
                const Text(
                  'Checkout Pesanan',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: darkBlue,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Informasi Penerima',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: darkBlue,
                  ),
                ),
                const SizedBox(height: 7),
                TextField(
                  controller: receiverNameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Nama penerima',
                    hintText: 'Masukkan nama lengkap penerima',
                    prefixIcon: const Icon(Icons.person_outline),
                    filled: true,
                    fillColor: const Color(0xFFF5FAFE),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                TextField(
                  controller: receiverPhoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Nomor HP penerima',
                    hintText: 'Contoh: 08xxxxxxxxxx',
                    prefixIcon: const Icon(Icons.phone_outlined),
                    filled: true,
                    fillColor: const Color(0xFFF5FAFE),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Alamat Pengantaran',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: darkBlue,
                  ),
                ),
                const SizedBox(height: 7),
                TextField(
                  controller: addressController,
                  maxLines: 2,
                  onChanged: (value) {
                    setSheetState(() {
                      shippingFee = freeShippingVoucher
                          ? 0
                          : _calculateShippingFee(deliveryMethod, value);
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Nama jalan, nomor rumah, RT/RW, kecamatan',
                    filled: true,
                    fillColor: const Color(0xFFF5FAFE),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () =>
                          _useCurrentLocation(addressController, setSheetState),
                      icon: const Icon(Icons.my_location, size: 17),
                      label: const Text('Gunakan lokasi sekarang'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _openGoogleMaps(addressController.text),
                      icon: const Icon(Icons.map_outlined, size: 17),
                      label: const Text('Lihat di Google Maps'),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                const Text(
                  'Metode Pengiriman',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: darkBlue,
                  ),
                ),
                ...['Reguler', 'Express', 'Ambil sendiri'].map(
                  (method) => RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(method),
                    subtitle: Text(
                      method == 'Express'
                          ? 'Lebih cepat dengan biaya lebih tinggi'
                          : method == 'Ambil sendiri'
                          ? 'Ambil pesanan langsung di penjual, gratis ongkir'
                          : 'Pengiriman standar dengan biaya berdasarkan perkiraan jarak',
                      style: const TextStyle(fontSize: 11),
                    ),
                    value: method,
                    groupValue: deliveryMethod,
                    onChanged: (value) {
                      if (value == null) return;
                      setSheetState(() {
                        deliveryMethod = value;
                        shippingFee = freeShippingVoucher
                            ? 0
                            : _calculateShippingFee(
                                deliveryMethod,
                                addressController.text,
                              );
                      });
                    },
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Catatan untuk penjual',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: darkBlue,
                  ),
                ),
                TextField(
                  maxLines: 2,
                  onChanged: (value) => foodNote = value,
                  decoration: InputDecoration(
                    hintText:
                        'Misalnya: sambal dipisah atau tingkat pedas dikurangi',
                    filled: true,
                    fillColor: const Color(0xFFF5FAFE),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Kode Promo (Opsional)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: darkBlue,
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: voucherController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          hintText: 'Masukkan kode promo',
                          isDense: true,
                          filled: true,
                          fillColor: const Color(0xFFF5FAFE),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: () {
                        final code = voucherController.text
                            .trim()
                            .toUpperCase();
                        setSheetState(() {
                          discount = 0;
                          freeShippingVoucher = false;
                          shippingFee = _calculateShippingFee(
                            deliveryMethod,
                            addressController.text,
                          );

                          PromoVoucher? selectedVoucher;

                          for (final voucher in promoVouchers) {
                            if (voucher.code.toUpperCase() == code &&
                                voucher.isActive) {
                              selectedVoucher = voucher;
                              break;
                            }
                          }

                          if (selectedVoucher == null) {
                            voucherMessage =
                                'Kode promo tidak ditemukan atau tidak aktif.';
                          } else if (selectedVoucher.type == 'shipping') {
                            freeShippingVoucher = true;
                            shippingFee = 0;
                            voucherMessage =
                                'Gratis ongkir berhasil diterapkan!';
                          } else if (selectedVoucher.type == 'percent') {
                            discount =
                                (subtotal * selectedVoucher.discountValue / 100)
                                    .round();
                            voucherMessage =
                                'Diskon ${selectedVoucher.discountValue.toStringAsFixed(0)}% berhasil diterapkan!';
                          }
                        });
                      },
                      child: const Text('Pakai'),
                    ),
                  ],
                ),
                if (voucherMessage.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      voucherMessage,
                      style: TextStyle(
                        fontSize: 11,
                        color: discount > 0 || freeShippingVoucher
                            ? Colors.green
                            : Colors.redAccent,
                      ),
                    ),
                  ),
                const SizedBox(height: 15),
                const Text(
                  'Pilih Metode Pembayaran',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: darkBlue,
                  ),
                ),
                const SizedBox(height: 7),
                Column(
                  children:
                      [
                        (
                          'QRIS',
                          Icons.qr_code_2,
                          'Bayar dengan memindai kode QRIS',
                        ),
                        (
                          'DANA',
                          Icons.account_balance_wallet_outlined,
                          'Lanjutkan melalui aplikasi DANA',
                        ),
                        (
                          'Transfer Bank',
                          Icons.account_balance_outlined,
                          'Instruksi transfer ditampilkan setelah checkout',
                        ),
                        (
                          'COD',
                          Icons.payments_outlined,
                          'Bayar tunai saat pesanan diterima atau diambil',
                        ),
                      ].map<Widget>((option) {
                        final selected = payment == option.$1;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                setSheetState(() {
                                  payment = option.$1;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? skyBlue.withOpacity(0.09)
                                      : const Color(0xFFF7FAFD),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: selected
                                        ? skyBlue
                                        : const Color(0xFFE1EAF2),
                                    width: selected ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Radio<String>(
                                      value: option.$1,
                                      groupValue: payment,
                                      activeColor: skyBlue,
                                      onChanged: (value) {
                                        if (value != null) {
                                          setSheetState(() {
                                            payment = value;
                                          });
                                        }
                                      },
                                    ),
                                    Icon(option.$2, color: skyBlue, size: 23),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            option.$1,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: darkBlue,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            option.$3,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: Colors.black54,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (selected)
                                      const Icon(
                                        Icons.check_circle,
                                        color: skyBlue,
                                        size: 21,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                ),
                const Divider(),
                _checkoutSummaryRow('Subtotal', _rupiah(subtotal)),
                const SizedBox(height: 5),
                _checkoutSummaryRow(
                  'Diskon promo',
                  '-${_rupiah(discount)}',
                  valueColor: Colors.green,
                ),
                const SizedBox(height: 5),
                _checkoutSummaryRow('Ongkos kirim', _rupiah(shippingFee)),
                const SizedBox(height: 8),
                _checkoutSummaryRow(
                  'Total pembayaran',
                  _rupiah(subtotal - discount + shippingFee),
                  bold: true,
                  valueColor: skyBlue,
                ),
                const SizedBox(height: 15),
                SizedBox(
                  width: double.infinity,
                  height: 49,
                  child: FilledButton(
                    onPressed: () async {
                      if (receiverNameController.text.trim().isEmpty ||
                          receiverPhoneController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Nama dan nomor HP penerima wajib diisi.',
                            ),
                          ),
                        );
                        return;
                      }
                      if (deliveryMethod != 'Ambil sendiri' &&
                          addressController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(
                            content: Text('Alamat pengantaran harus diisi.'),
                          ),
                        );
                        return;
                      }

                      final orderCode =
                          'PR${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
                      final total = subtotal - discount + shippingFee;
                      final status = payment == 'COD'
                          ? 'Pesanan diterima'
                          : 'Menunggu pembayaran';

                      setState(() {
                        orders.insert(0, {
                          'username': widget.username,
                          'customerName': widget.userName,
                          'code': orderCode,
                          'items': '${cart.length} item',
                          'total': _rupiah(total),
                          'payment': payment,
                          'delivery': deliveryMethod,
                          'receiverName': receiverNameController.text.trim(),
                          'receiverPhone': receiverPhoneController.text.trim(),
                          'note': foodNote,
                          'status': status,
                          'address': deliveryMethod == 'Ambil sendiri'
                              ? 'Ambil sendiri di lokasi penjual'
                              : addressController.text.trim(),
                        });
                        cart.clear();
                      });

                      await _saveOrders();
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setString(
                        'profileAddress',
                        addressController.text.trim(),
                      );
                      if (mounted) {
                        setState(() {
                          savedAddress = addressController.text.trim();
                        });
                      }

                      Navigator.pop(sheetContext);

                      if (payment == 'COD') {
                        _showOrderCreated(orderCode, payment, status);
                      } else {
                        _showPaymentGuide(
                          payment: payment,
                          orderCode: orderCode,
                          total: total,
                        );
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: skyBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Buat Pesanan',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(() {
      Future.delayed(const Duration(milliseconds: 500), () {
        receiverNameController.dispose();
        receiverPhoneController.dispose();
        addressController.dispose();
        voucherController.dispose();
      });
    });
  }

  Widget _checkoutSummaryRow(
    String label,
    String value, {
    bool bold = false,
    Color? valueColor,
  }) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        label,
        style: TextStyle(
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      Text(
        value,
        style: TextStyle(
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          color: valueColor,
          fontSize: bold ? 18 : 14,
        ),
      ),
    ],
  );

  void _showOrderCreated(String orderCode, String payment, String status) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: Colors.green, size: 54),
        title: const Text('Pesanan Berhasil Dibuat'),
        content: Text(
          'Pesanan $orderCode berhasil dicatat.\\n'
          'Pembayaran: $payment\\nStatus: $status\\n\\n'
          'Pantau perkembangan pesanan melalui halaman Pesanan.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              setState(() => selectedMenu = 3);
            },
            child: const Text('Lihat Pesanan'),
          ),
        ],
      ),
    );
  }

  void _showPaymentGuide({
    required String payment,
    required String orderCode,
    required int total,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              payment == 'QRIS'
                  ? Icons.qr_code_2
                  : payment == 'DANA'
                  ? Icons.account_balance_wallet
                  : Icons.account_balance,
              color: skyBlue,
              size: 48,
            ),
            const SizedBox(height: 10),
            Text(
              payment == 'QRIS'
                  ? 'Pembayaran QRIS'
                  : payment == 'DANA'
                  ? 'Pembayaran DANA'
                  : 'Transfer Bank',
              style: const TextStyle(
                color: darkBlue,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text('Pesanan $orderCode'),
            const SizedBox(height: 8),
            Text(
              _rupiah(total),
              style: const TextStyle(
                color: skyBlue,
                fontWeight: FontWeight.bold,
                fontSize: 25,
              ),
            ),
            const SizedBox(height: 18),
            if (payment == 'QRIS')
              Container(
                width: 220,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5FAFE),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFD8EAF8)),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.qr_code_2, size: 100, color: darkBlue),
                    SizedBox(height: 8),
                    Text(
                      'QRIS merchant belum dihubungkan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: darkBlue,
                      ),
                    ),
                  ],
                ),
              )
            else if (payment == 'DANA')
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: lightBlue,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'Pembayaran DANA memerlukan tautan pembayaran merchant atau integrasi payment gateway agar nominal dan penerima terisi otomatis.',
                  textAlign: TextAlign.center,
                  style: TextStyle(height: 1.45, color: darkBlue),
                ),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: lightBlue,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.account_balance, color: darkBlue),
                        SizedBox(width: 8),
                        Text(
                          'Instruksi Transfer Bank',
                          style: TextStyle(
                            color: darkBlue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Rekening tujuan belum tersedia. Pihak PapanRasa perlu mengatur nama bank, nomor rekening, dan nama pemilik rekening sebelum pembayaran transfer dapat digunakan.',
                      style: TextStyle(color: darkBlue, height: 1.4),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Jangan transfer ke rekening yang tidak tercantum pada instruksi resmi.',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            if (payment == 'DANA')
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async {
                    final uri = Uri.parse('https://link.dana.id/');
                    final opened = await launchUrl(
                      uri,
                      mode: LaunchMode.externalApplication,
                    );
                    if (!opened && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'DANA belum dapat dibuka pada perangkat ini.',
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Buka DANA'),
                ),
              )
            else if (payment == 'QRIS')
              const Text(
                'Kode QR pembayaran resmi akan muncul setelah PapanRasa dihubungkan dengan QRIS merchant atau penyedia pembayaran.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.black54),
              )
            else
              const Text(
                'Pembayaran transfer belum dapat dilakukan sampai rekening resmi PapanRasa dikonfigurasi.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
            const SizedBox(height: 12),
            const Text(
              'Status pesanan tetap Menunggu pembayaran sampai transaksi diverifikasi. Tampilan ini belum memproses atau mengonfirmasi pembayaran.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Colors.black54),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  setState(() => selectedMenu = 3);
                },
                child: const Text('Lihat Pesanan'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _cancelOrder(int index) async {
    final order = orders[index];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Batalkan pesanan?'),
        content: Text(
          'Pesanan ${order['code']} akan dibatalkan. Tindakan ini tidak bisa diurungkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, batalkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() {
      orders[index]['status'] = 'Dibatalkan';
    });
    await _saveOrders();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pesanan berhasil dibatalkan.')),
    );
  }

  Widget _buildOrders() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Text(
            'Pesanan Saya',
            style: TextStyle(
              color: darkBlue,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Expanded(
          child: orders.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 70,
                        color: skyBlue,
                      ),
                      SizedBox(height: 12),
                      Text('Belum ada pesanan'),
                      Text(
                        'Pesanan yang selesai checkout akan muncul di sini.',
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    return Card(
                      color: Colors.white,
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: Color(0xFFE7F0F7)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  order['code']!,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: darkBlue,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: order['status'] == 'Dibatalkan'
                                        ? const Color(0xFFFFEBEE)
                                        : order['status'] ==
                                              'Menunggu pembayaran'
                                        ? const Color(0xFFFFF4DB)
                                        : const Color(0xFFE8F5E9),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    order['status']!,
                                    style: TextStyle(
                                      color: order['status'] == 'Dibatalkan'
                                          ? Colors.red
                                          : order['status'] ==
                                                'Menunggu pembayaran'
                                          ? Colors.deepOrange
                                          : Colors.green,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${order['items']} • ${order['delivery'] ?? 'Reguler'} • ${order['payment']}',
                            ),
                            if ((order['receiverName'] ?? '').isNotEmpty) ...[
                              const SizedBox(height: 5),
                              Text(
                                'Penerima: ${order['receiverName']} • ${order['receiverPhone'] ?? '-'}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                            const SizedBox(height: 4),
                            Text(
                              order['address']!,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.black54,
                              ),
                            ),
                            const Divider(height: 18),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Total'),
                                Text(
                                  order['total']!,
                                  style: const TextStyle(
                                    color: skyBlue,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                            if (order['status'] == 'Menunggu pembayaran') ...[
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () => _cancelOrder(index),
                                  icon: const Icon(
                                    Icons.cancel_outlined,
                                    color: Colors.red,
                                  ),
                                  label: const Text(
                                    'Batalkan pesanan',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                      color: Color(0xFFFFCDD2),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ==========================================
  // HALAMAN PROFIL
  // ==========================================

  Widget _buildProfile() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
      children: [
        const Text(
          'Profil Saya',
          style: TextStyle(
            color: darkBlue,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        const Text('Kelola informasi dan aktivitas akun PapanRasa.'),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF168BE0), Color(0xFF75C9FF)],
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              InkWell(
                onTap: _chooseAvatar,
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    _profileAvatar(selectedAvatar, radius: 39),
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(
                        color: darkBlue,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.edit,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Pengguna PapanRasa',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton.icon(
                          onPressed: _editProfileName,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.zero,
                          ),
                          icon: const Icon(Icons.edit, size: 14),
                          label: const Text('Edit nama'),
                        ),
                        TextButton(
                          onPressed: _chooseAvatar,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.zero,
                          ),
                          child: const Text('Ubah avatar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _profileStat(
                '${orders.length}',
                'Pesanan',
                Icons.receipt_long,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _profileStat(
                '${favorites.length}',
                'Favorit',
                Icons.favorite,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _profileStat(
                '${cart.length}',
                'Keranjang',
                Icons.shopping_bag,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _profileSectionTitle('Aktivitas Saya'),
        _profileTile(
          Icons.receipt_long_outlined,
          'Pesanan Saya',
          '${orders.length} pesanan tersimpan',
          () => setState(() => selectedMenu = 3),
        ),
        _profileTile(
          Icons.favorite_border,
          'Favorit Saya',
          '${favorites.length} makanan tersimpan',
          _showFavorites,
        ),
        _profileTile(
          Icons.shopping_cart_outlined,
          'Keranjang Saya',
          '${cart.length} item di keranjang',
          () => setState(() => selectedMenu = 2),
        ),
        const SizedBox(height: 10),
        _profileSectionTitle('Pengaturan Akun'),
        _profileTile(
          Icons.person_outline,
          'Ubah Nama',
          profileName,
          _editProfileName,
        ),
        _profileTile(
          Icons.location_on_outlined,
          'Alamat Saya',
          savedAddress,
          _editAddress,
        ),
        _profileTile(
          Icons.confirmation_number_outlined,
          'Voucher Saya',
          'Promo pilihan untuk pesananmu',
          _showVouchers,
        ),
        const SizedBox(height: 10),
        _profileSectionTitle('Bantuan & Informasi'),
        _profileTile(
          Icons.help_outline,
          'Pusat Bantuan',
          'Panduan penggunaan aplikasi',
          _showHelp,
        ),
        _profileTile(
          Icons.info_outline,
          'Tentang PapanRasa',
          'Rasa Lokal, Cerita Istimewa',
          _showAbout,
        ),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: () => setState(() => selectedMenu = 0),
          icon: const Icon(Icons.home_outlined),
          label: const Text('Kembali ke Beranda'),
          style: OutlinedButton.styleFrom(
            foregroundColor: skyBlue,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () async {
            final shouldLogout = await showDialog<bool>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: const Text('Keluar dari akun?'),
                content: const Text(
                  'Kamu akan kembali ke halaman login. '
                  'Data pesanan, favorit, dan keranjang tetap tersimpan.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: const Text('Batal'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: Colors.red),
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: const Text('Logout'),
                  ),
                ],
              ),
            );

            if (shouldLogout == true && mounted) {
              await widget.onLogout();
            }
          },
          icon: const Icon(Icons.logout),
          label: const Text('Keluar dari Akun'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.red,
            side: const BorderSide(color: Colors.redAccent),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
        const SizedBox(height: 12),
        const Center(
          child: Text(
            'PapanRasa • Kuliner Lokal Balikpapan',
            style: TextStyle(color: Colors.black38, fontSize: 11),
          ),
        ),
      ],
    );
  }

  Widget _profileStat(String value, String label, IconData icon) => Container(
    padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 5),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: const Color(0xFFE5EFF7)),
    ),
    child: Column(
      children: [
        Icon(icon, color: skyBlue),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 17,
            color: darkBlue,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Colors.black54),
        ),
      ],
    ),
  );

  void _showVouchers() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * 0.75,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.black26,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Voucher Saya',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: darkBlue,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,

                    children: [
                      ...promoVouchers
                          .where((voucher) => voucher.isActive)
                          .map(
                            (voucher) => _voucherRow(
                              voucher.code,
                              voucher.title,
                              voucher.description,
                            ),
                          )
                          .toList(),

                      if (promoVouchers
                          .where((voucher) => voucher.isActive)
                          .isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(20),
                          child: Center(
                            child: Text('Belum ada voucher yang tersedia.'),
                          ),
                        ),

                      const SizedBox(height: 8),
                      const Text(
                        'Masukkan kode promo saat checkout untuk menikmati penawaran.',
                        style: TextStyle(fontSize: 11, color: Colors.black54),
                      ),
                      const SizedBox(height: 12),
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

  Widget _voucherRow(String code, String title, String subtitle) => Card(
    color: lightBlue,
    child: ListTile(
      leading: const Icon(Icons.confirmation_number, color: skyBlue),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text('$subtitle • $code'),
      trailing: IconButton(
        icon: const Icon(Icons.copy),
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gunakan kode $code saat checkout.')),
          );
        },
      ),
    ),
  );

  void _showHelp() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.of(context).size.height * .88,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Pusat Bantuan',
              style: TextStyle(
                color: darkBlue,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Temukan jawaban dan panduan menggunakan PapanRasa.',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.network(
                'https://images.unsplash.com/photo-1556740749-887f6717d7e4?w=1000',
                height: 145,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 145,
                  color: lightBlue,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.support_agent,
                    size: 55,
                    color: skyBlue,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Pertanyaan yang sering diajukan',
              style: TextStyle(
                color: darkBlue,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            _helpFaq(
              'Bagaimana cara memesan makanan?',
              'Pilih makanan dari Beranda atau Jelajah, buka detail menu, tekan Tambah ke Keranjang, lalu lanjutkan ke Checkout.',
            ),
            _helpFaq(
              'Bagaimana mengubah alamat pengantaran?',
              'Buka Profil > Alamat Saya untuk mengubah alamat. Kamu juga dapat menggunakan lokasi perangkat saat Checkout.',
            ),
            _helpFaq(
              'Apa perbedaan Reguler dan Express?',
              'Reguler menggunakan tarif pengiriman standar. Express memiliki tarif lebih tinggi. Ambil sendiri tidak dikenakan ongkos kirim.',
            ),
            _helpFaq(
              'Bagaimana cara membayar dengan QRIS?',
              'Pilih QRIS saat Checkout. Kode QR pembayaran merchant akan ditampilkan setelah integrasi QRIS resmi tersedia.',
            ),
            _helpFaq(
              'Bagaimana cara membayar dengan DANA?',
              'Pilih DANA saat Checkout untuk membuka layanan DANA. Pembayaran otomatis memerlukan tautan merchant atau payment gateway.',
            ),
            _helpFaq(
              'Di mana melihat status pesanan?',
              'Buka tab Pesanan pada navigasi bawah atau pilih Pesanan Saya dari halaman Profil.',
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: lightBlue,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.report_problem_outlined, color: skyBlue),
                      SizedBox(width: 8),
                      Text(
                        'Ada kendala dengan pesanan?',
                        style: TextStyle(
                          color: darkBlue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Catat nomor pesanan dan jelaskan kendala yang kamu alami.',
                    style: TextStyle(fontSize: 12, color: darkBlue),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _showComplaintForm(),
                      icon: const Icon(Icons.edit_note),
                      label: const Text('Buat laporan kendala'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => UserComplaintReportsPage(
                              username: widget.username,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.history),
                      label: const Text('Riwayat laporan saya'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Saluran layanan pelanggan resmi belum dikonfigurasi pada aplikasi ini.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  Widget _helpFaq(String question, String answer) => Card(
    color: const Color(0xFFF8FBFE),
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 8),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: Color(0xFFE7F0F7)),
    ),
    child: ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 14),
      childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      title: Text(
        question,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: darkBlue,
          fontSize: 13,
        ),
      ),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            answer,
            style: const TextStyle(
              fontSize: 12,
              height: 1.45,
              color: Colors.black87,
            ),
          ),
        ),
      ],
    ),
  );

  void _showComplaintForm() {
    String orderCode = '';
    String message = '';

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Laporan Kendala'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Nomor pesanan (opsional)',
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
                  orderCode = value;
                },
              ),
              const SizedBox(height: 10),
              TextField(
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Ceritakan kendala yang dialami',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
                  message = value;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
            },
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final reportMessage = message.trim();
              final reportOrderCode = orderCode.trim();

              if (reportMessage.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Ceritakan kendala yang dialami terlebih dahulu.',
                    ),
                  ),
                );
                return;
              }

              final prefs = await SharedPreferences.getInstance();
              final saved = prefs.getString('complaintReports');

              List<Map<String, String>> reports = [];

              if (saved != null) {
                try {
                  final decoded = jsonDecode(saved) as List<dynamic>;
                  reports = decoded.map((item) {
                    return Map<String, String>.from(item as Map);
                  }).toList();
                } catch (e) {
                  debugPrint('Gagal membaca laporan: $e');
                }
              }

              reports.add({
                'username': widget.username,
                'reporterName': widget.userName,
                'orderCode': reportOrderCode.isEmpty ? '-' : reportOrderCode,
                'message': reportMessage,
                'date': DateTime.now().toIso8601String(),
                'status': 'Baru',
              });

              await prefs.setString('complaintReports', jsonEncode(reports));

              if (!dialogContext.mounted) return;

              Navigator.pop(dialogContext);

              if (!mounted) return;

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Laporan kendala berhasil disimpan.'),
                ),
              );
            },
            child: const Text('Simpan laporan'),
          ),
        ],
      ),
    );
  }

  void _showAbout() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.of(context).size.height * .9,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                alignment: Alignment.bottomLeft,
                children: [
                  Image.network(
                    'https://images.unsplash.com/photo-1547592180-85f173990554?w=1200',
                    height: 220,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 220,
                      color: lightBlue,
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.restaurant,
                        size: 70,
                        color: skyBlue,
                      ),
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xCC123B70)],
                      ),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'PapanRasa',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Rasa Lokal, Cerita Istimewa',
                          style: TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Cerita PapanRasa',
              style: TextStyle(
                color: darkBlue,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'PapanRasa adalah aplikasi kuliner yang berfokus pada ragam makanan dan minuman di Balikpapan. Aplikasi ini dirancang untuk memudahkan pengguna menemukan menu, mengenal penjual, menyimpan favorit, dan mengatur pesanan dalam satu tempat.',
              style: TextStyle(height: 1.5),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _aboutFeatureCard(
                    Icons.visibility_outlined,
                    'Visi',
                    'Mengenalkan kekayaan kuliner Balikpapan melalui pengalaman digital yang mudah digunakan.',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _aboutFeatureCard(
                    Icons.flag_outlined,
                    'Misi',
                    'Membantu pengguna menemukan makanan dan memberi ruang promosi bagi UMKM lokal.',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Kenapa menggunakan PapanRasa?',
              style: TextStyle(
                color: darkBlue,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            _aboutBullet(
              Icons.explore_outlined,
              'Jelajahi aneka kategori kuliner lokal.',
            ),
            _aboutBullet(
              Icons.storefront_outlined,
              'Kenali penjual dan lokasi usahanya.',
            ),
            _aboutBullet(
              Icons.shopping_bag_outlined,
              'Atur keranjang, alamat, dan pengiriman.',
            ),
            _aboutBullet(
              Icons.favorite_border,
              'Simpan menu yang ingin dicoba.',
            ),
            const SizedBox(height: 18),
            const Text(
              'Cara menggunakan aplikasi',
              style: TextStyle(
                color: darkBlue,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            _aboutStep(
              '01',
              'Pilih menu',
              'Cari makanan dari Beranda atau Jelajah.',
            ),
            _aboutStep(
              '02',
              'Masukkan keranjang',
              'Periksa detail menu dan tambahkan ke keranjang.',
            ),
            _aboutStep(
              '03',
              'Checkout',
              'Atur alamat, metode pengiriman, dan pembayaran.',
            ),
            _aboutStep(
              '04',
              'Pantau pesanan',
              'Lihat informasi pesanan pada tab Pesanan.',
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: lightBlue,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(
                children: [
                  Text('💙', style: TextStyle(fontSize: 34)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Setiap pilihan kuliner lokal ikut memperkenalkan usaha dan cita rasa yang tumbuh di Balikpapan.',
                      style: TextStyle(
                        color: darkBlue,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Informasi Privasi',
              style: TextStyle(
                color: darkBlue,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Data profil, alamat, favorit, dan riwayat pesanan pada versi ini disimpan secara lokal di perangkat menggunakan penyimpanan aplikasi. Jangan memasukkan informasi pembayaran rahasia. Kebijakan ini perlu diperbarui apabila aplikasi dihubungkan ke server atau layanan pembayaran.',
              style: TextStyle(fontSize: 12, height: 1.45),
            ),
            const SizedBox(height: 16),
            const Center(
              child: Text(
                'PapanRasa • Kuliner Lokal Balikpapan',
                style: TextStyle(color: Colors.black45, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _aboutFeatureCard(
    IconData icon,
    String title,
    String body,
  ) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: lightBlue,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: skyBlue, size: 25),
        const SizedBox(height: 8),
        Text(
          title,
          style: const TextStyle(color: darkBlue, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        Text(
          body,
          style: const TextStyle(color: darkBlue, fontSize: 11, height: 1.35),
        ),
      ],
    ),
  );

  Widget _aboutBullet(IconData icon, String textValue) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Row(
      children: [
        Icon(icon, color: skyBlue, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(textValue, style: const TextStyle(fontSize: 13))),
      ],
    ),
  );

  Widget _aboutStep(String number, String title, String body) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: skyBlue,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            number,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: darkBlue,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              Text(body, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _profileSectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(left: 4, top: 8, bottom: 8),
    child: Text(
      title,
      style: const TextStyle(
        color: darkBlue,
        fontSize: 15,
        fontWeight: FontWeight.bold,
      ),
    ),
  );

  Widget _profileTile(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) => Card(
    color: Colors.white,
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 8),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: Color(0xFFE7F0F7)),
    ),
    child: ListTile(
      onTap: onTap,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: lightBlue,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: skyBlue),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, color: darkBlue),
      ),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11)),
      trailing: const Icon(Icons.chevron_right, color: Colors.black38),
    ),
  );

  void _showProfileInfo(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}

class BalikpapanInfoPage extends StatelessWidget {
  final String emoji;
  final String title;
  final String description;
  final List<String> items;

  const BalikpapanInfoPage({
    super.key,
    required this.emoji,
    required this.title,
    required this.description,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FD),
      appBar: AppBar(
        backgroundColor: const Color(0xFF123B70),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(title),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF123B70), Color(0xFF168BE0)],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 65)),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Mengenal kekayaan lokal Balikpapan',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Tentang kategori ini',
              style: TextStyle(
                color: Color(0xFF123B70),
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              description,
              style: const TextStyle(
                fontSize: 14,
                height: 1.7,
                color: Color(0xFF526477),
              ),
            ),
            const SizedBox(height: 25),
            const Text(
              'Yang bisa kamu temukan',
              style: TextStyle(
                color: Color(0xFF123B70),
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ...items.map(
              (item) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(.04),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: Color(0xFF168BE0),
                      size: 21,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: const Color(0xFFE5F3FF),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.restaurant_menu,
                    color: Color(0xFF168BE0),
                    size: 28,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Jelajahi berbagai pilihan makanan '
                      'dan produk UMKM lokal melalui PapanRasa!',
                      style: TextStyle(
                        color: Color(0xFF123B70),
                        fontSize: 12,
                        height: 1.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }
}
