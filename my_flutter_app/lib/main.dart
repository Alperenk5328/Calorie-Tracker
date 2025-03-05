import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'Support.dart';
import 'UserEntry.dart';
import 'dart:convert';

class AppProvider extends ChangeNotifier {
  final TextEditingController name = TextEditingController();
  final TextEditingController surname = TextEditingController();
  final TextEditingController email = TextEditingController();
  final TextEditingController password = TextEditingController();
  final TextEditingController age = TextEditingController();
  final TextEditingController weight = TextEditingController();

  UserEntry? _currentUser;

  UserEntry? get currentUser => _currentUser;

  // Yeni kullanıcı ekleme
  void addUserEntry() {
    var newUser = UserEntry(
      name: name.text,
      surname: surname.text,
      email: email.text,
      password: password.text,
      age: int.tryParse(age.text) ?? 0, // String’i int’e çevir
      weight: double.tryParse(weight.text) ?? 0.0, // String’i double’a çevir

    );

    String jsonString = jsonEncode(newUser.toMap());


    ///$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$
    ///hocam burda new user ilk sayfadan alınan veri _currentUser 2. sayfaya gönderilem veri
    /// burda ben direk aktarımı yapıyorum sen ne test edersen et
    ///$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$

    newUser=UserEntry.fromJson(jsonString);
    _currentUser = newUser;


    notifyListeners();
  }


  void RegisterButton(BuildContext context) {
    addUserEntry();
    Navigator.pushNamed(context, 'b');
  }
}

















































void main() {
  runApp(
    ChangeNotifierProvider(
      create: (context) => AppProvider(),
      child: App(),
    ),
  );
}


class App extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      initialRoute: 'a',
      routes: {
        'a': (context) => RegisterPage(),
        'b': (context) => ProfilePage(),
      },
    );
  }
}

class RegisterPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    var provider = Provider.of<AppProvider>(context);

    return Scaffold(
      backgroundColor: Colors.green.shade50,
      body: CustomContainer(),


    );
  }
}

class ProfilePage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    var provider = Provider.of<AppProvider>(context);

    return Scaffold(
      backgroundColor: Colors.green.shade50,
      body:

      CustomList()


    );
  }
}



