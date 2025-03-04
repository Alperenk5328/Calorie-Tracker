import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (context) => AppProvider(),
      child: App(),
    ),
  );
}

class AppProvider extends ChangeNotifier {
  int _currentIndex = 0;

  int get currentIndex => _currentIndex;

  set currentIndex(int index) {
    _currentIndex = index;
    notifyListeners(); // Notify listeners when the index changes
  }

}

class App extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      initialRoute: 'a',
      routes: {
        'a': (context) => HomePage(),
        'b': (context) => Page2(),
        'c': (context) => Page3(),
      },
    );
  }
}

class HomePage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    var provider = Provider.of<AppProvider>(context);

    return Scaffold(
      backgroundColor: Colors.grey.shade400,
      appBar:CustomAppBar(title: "CaloriCounter"),
      bottomNavigationBar: CustomNavigation(),

    );
  }
}

class Page2 extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    var provider = Provider.of<AppProvider>(context);

    return Scaffold(
      backgroundColor: Colors.grey.shade400,
      appBar:CustomAppBar(title: "Counter"),
      bottomNavigationBar: CustomNavigation(),

    );
  }
}

class Page3 extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    var provider = Provider.of<AppProvider>(context);

    return Scaffold(
      backgroundColor: Colors.grey.shade400,
      appBar:CustomAppBar(title: "Calori"),
      bottomNavigationBar: CustomNavigation(),

    );
  }
}


class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;  // Dışarıdan alınacak başlık

  // Constructor, başlık parametresini alır
  CustomAppBar({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      child: AppBar(
        backgroundColor: Colors.green.shade200,
        title: Text(title),  // Title'ı dışarıdan alır
        flexibleSpace: ClipRRect(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.green.shade200,Colors.green.shade200],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
        ),
        centerTitle: true,
        toolbarOpacity: 1,
        toolbarHeight: 60.0,
        leadingWidth: 60.0,
        titleTextStyle: TextStyle(
          color: Colors.black,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          letterSpacing: 10,
          shadows: [
            Shadow(
              blurRadius: 1.0,
              color: Colors.black.withOpacity(0.5),
              offset: Offset(1.0, 0.0),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(60.0);
}


class CustomNavigation extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        return  BottomNavigationBar(
          backgroundColor: Colors.green.shade200,
          type: BottomNavigationBarType.fixed,
          items: [
            BottomNavigationBarItem(
              icon: Icon(Icons.home),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.book),
              label: 'Books',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
          currentIndex: provider.currentIndex, // Use the provider's currentIndex
          onTap: (int index) {
            provider.currentIndex = index; // Update the current index in the provider

            // Navigate to the respective route based on index
            if (index == 0) {
              Navigator.pushNamed(context, 'a');
            } else if (index == 1) {
              Navigator.pushNamed(context, 'b');
            } else if (index == 2) {
              Navigator.pushNamed(context, 'c');
            }
          },
          elevation: 10.0,
          selectedItemColor: Colors.black,
          unselectedItemColor: Colors.grey,
          iconSize: 30.0,
          selectedFontSize: 16.0,
          unselectedFontSize: 12.0,
        );
      },
    );
  }
}
/*provider tarafı

*/
