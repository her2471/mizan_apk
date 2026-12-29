import 'package:flutter/material.dart';
import 'services/mizan_api_service.dart';

void main() {
  runApp(const MizanApp());
}

class MizanApp extends StatelessWidget {
  const MizanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mizan Environmental',
      theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
      home: const LoginPage(),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _baseUrlCtrl =
      TextEditingController(text: 'https://mizan-testing.kesug.com/api');
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _baseUrlCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = MizanApiService(baseUrl: _baseUrlCtrl.text.trim());
    try {
      final res = await api.login(_emailCtrl.text.trim(), _passCtrl.text);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => HomePage(
            api: api,
            user: res['user'] as Map<String, dynamic>,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login Mizan')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _baseUrlCtrl,
              decoration: const InputDecoration(labelText: 'API Base URL'),
            ),
            TextField(
              controller: _emailCtrl,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            TextField(
              controller: _passCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            const SizedBox(height: 16),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _loading ? null : _submit,
              child: Text(_loading ? 'Memproses...' : 'Masuk'),
            ),
          ],
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.api, required this.user});
  final MizanApiService api;
  final Map<String, dynamic> user;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;
  List<dynamic> _items = [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadTab(0);
  }

  Future<void> _loadTab(int index) async {
    setState(() {
      _tab = index;
      _loading = true;
      _error = null;
    });
    try {
      final data = switch (index) {
        0 => await widget.api.fetchEquipment(),
        1 => await widget.api.fetchBookings(),
        2 => await widget.api.fetchRentals(),
        3 => await widget.api.fetchInvoices(),
        4 => await widget.api.fetchQuotations(),
        _ => await widget.api.fetchNda(),
      };
      if (!mounted) return;
      setState(() => _items = data);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.user['name']} (${widget.user['role']})'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await widget.api.logout();
              if (!context.mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
              );
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(_error!),
                  ),
                )
              : ListView.builder(
                  itemCount: _items.length,
                  itemBuilder: (_, i) {
                    final row = _items[i] as Map<String, dynamic>;
                    final title = row['equipment_name'] ??
                        row['booking_code'] ??
                        row['doc_number'] ??
                        row['reference_code'] ??
                        'Item #${row['id']}';
                    final subtitle = row['status'] ??
                        row['status_label'] ??
                        row['equipment_code'] ??
                        '';
                    return ListTile(
                      title: Text('$title'),
                      subtitle: Text('$subtitle'),
                    );
                  },
                ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _loadTab,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.science), label: 'Alat'),
          NavigationDestination(icon: Icon(Icons.event_note), label: 'Booking'),
          NavigationDestination(icon: Icon(Icons.local_shipping), label: 'Rental'),
          NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Invoice'),
          NavigationDestination(icon: Icon(Icons.request_quote), label: 'QTN'),
          NavigationDestination(icon: Icon(Icons.verified_user), label: 'NDA'),
        ],
      ),
    );
  }
}
