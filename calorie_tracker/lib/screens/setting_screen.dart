import 'package:flutter/material.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  _SettingsScreenState createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {

  String isim = "Ahmet Yılmaz";
  int kilo = 70;
  int boy = 175;
  String profilFotoUrl = "https://www.example.com/profil-foto.jpg"; // Profil fotoğrafı URL'si


  TextEditingController isimController = TextEditingController();
  TextEditingController kiloController = TextEditingController();
  TextEditingController boyController = TextEditingController();

  @override
  void initState() {
    super.initState();

    isimController.text = isim;
    kiloController.text = kilo.toString();
    boyController.text = boy.toString();
  }

  @override
  void dispose() {
    // Dispose controllers when not needed
    isimController.dispose();
    kiloController.dispose();
    boyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Bilgileri', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profil fotoğrafı
            Center(
              child: CircleAvatar(
                radius: 50,
                backgroundImage: NetworkImage(profilFotoUrl),
              ),
            ),
            SizedBox(height: 16),
            // İsim TextField
            TextField(
              controller: isimController,
              decoration: InputDecoration(
                labelText: 'İsim',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 16),
            // Boy ve Kilo TextField
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: boyController,
                    decoration: InputDecoration(
                      labelText: 'Boy (cm)',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: TextField(
                    controller: kiloController,
                    decoration: InputDecoration(
                      labelText: 'Kilo (kg)',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            // Save Button
            ElevatedButton(
              onPressed: () {
                setState(() {
                  // Update values from controllers
                  isim = isimController.text;
                  kilo = int.tryParse(kiloController.text) ?? kilo;
                  boy = int.tryParse(boyController.text) ?? boy;
                });

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Bilgiler güncellendi!')),
                );
              },
              child: Text('Bilgileri Kaydet'),
            ),
          ],
        ),
      ),
    );
  }
}
