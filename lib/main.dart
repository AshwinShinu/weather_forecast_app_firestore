import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'update_weather_page.dart';
import 'login_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: LoginPage(),
  ));
}

// ---------------- MODEL ----------------
class WeatherItem {
  final String? id;
  final String city;
  final String description;
  final int temp;

  const WeatherItem({
    this.id,
    required this.city,
    required this.description,
    required this.temp,
  });

  Map<String, dynamic> toMap() {
    return {
      'city': city,
      'description': description,
      'temp': temp,
    };
  }

  factory WeatherItem.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return WeatherItem(
      id: doc.id,
      city: data['city'],
      description: data['description'],
      temp: data['temp'],
    );
  }
}

// ---------------- APP ROOT ----------------
class WeatherForecastApp extends StatelessWidget {
  const WeatherForecastApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Weather Forecast (Firestore)',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const HomePage(),
    );
  }
}

class HomePageWithUser extends StatelessWidget {
  final String name;
  const HomePageWithUser({super.key, required this.name});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Welcome, $name 👋'),
        automaticallyImplyLeading: false,
      ),
      body: const HomePage(),
    );
  }
}

// ---------------- HOME PAGE (with Search) ----------------
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final CollectionReference weatherRef =
      FirebaseFirestore.instance.collection('weather');
  final TextEditingController _searchCtrl = TextEditingController();

  String _searchQuery = '';

  void _openAddForm() async {
    final result = await Navigator.push<WeatherItem>(
      context,
      MaterialPageRoute(builder: (_) => const AddWeatherPage()),
    );
    if (result != null) {
      await weatherRef.add(result.toMap());
    }
  }

  void _removeItem(String id) async {
    await weatherRef.doc(id).delete();
  }

  void _openSummary(List<WeatherItem> items) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SummaryPage(items: items)),
    );
  }

  void _openUpdatePage() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const UpdateWeatherPage()),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Weather Forecast (Firestore)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Update Weather Info',
            onPressed: _openUpdatePage,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search by city...',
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
                border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onChanged: (value) => setState(() => _searchQuery = value.trim()),
            ),
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: weatherRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];
          var items = docs.map((d) => WeatherItem.fromDoc(d)).toList();

          // 🔍 Filter by city name (case-insensitive)
          if (_searchQuery.isNotEmpty) {
            items = items
                .where((e) =>
                    e.city.toLowerCase().contains(_searchQuery.toLowerCase()))
                .toList();
          }

          if (items.isEmpty) {
            return const Center(
                child: Text('No weather data found for this search.'));
          }

          return ListView(
            padding: const EdgeInsets.all(8),
            children: [
              ...List.generate((items.length / 2).ceil(), (rowIndex) {
                final firstIndex = rowIndex * 2;
                final secondIndex = firstIndex + 1;

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildWeatherCard(items[firstIndex]),
                      ),
                      const SizedBox(width: 8),
                      if (secondIndex < items.length)
                        Expanded(
                          child: _buildWeatherCard(items[secondIndex]),
                        )
                      else
                        const Expanded(child: SizedBox()),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 12),
              if (items.length >= 2)
                Card(
                  color: Colors.blue.shade50,
                  elevation: 2,
                  child: ListTile(
                    leading: const Icon(
                      Icons.bar_chart_rounded,
                      color: Colors.blueAccent,
                    ),
                    title: const Text('Weekly Summary'),
                    subtitle: const Text('See overall weather insights'),
                    trailing:
                        const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                    onTap: () => _openSummary(items),
                  ),
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddForm,
        tooltip: 'Add weather item',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildWeatherCard(WeatherItem item) {
    return Card(
      elevation: 3,
      child: InkWell(
        onTap: () => _showDetails(item),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.blue.shade100,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '${item.temp}°',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade900,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.city,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                item.description,
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 8),
              IconButton(
                icon: const Icon(Icons.delete_outline,
                    color: Colors.red, size: 20),
                onPressed: () => _removeItem(item.id!),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDetails(WeatherItem item) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(item.city),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Temperature: ${item.temp}°C'),
            const SizedBox(height: 8),
            Text('Condition: ${item.description}'),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'))
        ],
      ),
    );
  }
}

// ---------------- ADD WEATHER PAGE ----------------
class AddWeatherPage extends StatefulWidget {
  const AddWeatherPage({super.key});

  @override
  State<AddWeatherPage> createState() => _AddWeatherPageState();
}

class _AddWeatherPageState extends State<AddWeatherPage> {
  final _formKey = GlobalKey<FormState>();
  final _cityCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _tempCtrl = TextEditingController();

  @override
  void dispose() {
    _cityCtrl.dispose();
    _descCtrl.dispose();
    _tempCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final item = WeatherItem(
      city: _cityCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      temp: int.parse(_tempCtrl.text.trim()),
    );
    Navigator.pop(context, item);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Weather Details')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _cityCtrl,
                decoration: const InputDecoration(
                  labelText: 'City',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _tempCtrl,
                decoration: const InputDecoration(
                  labelText: 'Temp (°C)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (v) {
                  final val = int.tryParse(v ?? '');
                  if (val == null) return 'Enter a number';
                  if (val < -100 || val > 100) return 'Unrealistic temp';
                  return null;
                },
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.save),
                label: const Text('Save to Firestore'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------- SUMMARY PAGE ----------------
class SummaryPage extends StatelessWidget {
  final List<WeatherItem> items;

  const SummaryPage({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Weekly Summary')),
        body: const Center(child: Text('No data available')),
      );
    }

    final avgTemp =
    (items.map((e) => e.temp).reduce((a, b) => a + b) / items.length)
        .toStringAsFixed(1);
    final hottest = items.reduce((a, b) => a.temp > b.temp ? a : b);
    final coldest = items.reduce((a, b) => a.temp < b.temp ? a : b);

    return Scaffold(
      appBar: AppBar(title: const Text('Weekly Summary')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wb_sunny_outlined, size: 80, color: Colors.orange),
            const SizedBox(height: 20),
            Text('Average Temperature: $avgTemp°C'),
            Text('Hottest City: ${hottest.city} (${hottest.temp}°C)',
                style: const TextStyle(color: Colors.red)),
            Text('Coldest City: ${coldest.city} (${coldest.temp}°C)',
                style: const TextStyle(color: Colors.blue)),
          ],
        ),
      ),
    );
  }
}
