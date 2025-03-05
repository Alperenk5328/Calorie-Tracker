import 'main.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'UserEntry.dart';

class CustomContainer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    var provider = Provider.of<AppProvider>(context);
    return Center(
      child: Container(
        padding: EdgeInsets.all(20), // İç boşluk
        width: 600, // Genişlik
        height: 500, // Yükseklik (2 widget sığması için artırıldı)
        decoration: BoxDecoration(
          color: Colors.white, // Arka plan rengi
          borderRadius: BorderRadius.circular(20), // Kenarları yuvarlatma
          border: Border.all(color: Colors.grey.shade400, width: 3), // Beyaz kenarlık ekleme
          boxShadow: [ // Gölge efekti ekleme
            BoxShadow(
              color: Colors.black26,
              blurRadius: 10,
              spreadRadius: 2,
              offset: Offset(4, 4),
            ),
          ],
        ),
        transformAlignment: Alignment.center, // Transform merkezi
        child: Column(
          children: [
            CustomTextField(controller: provider.name, label: "Name"),
            CustomTextField(controller: provider.surname, label: "surname"),
            CustomTextField(controller: provider.email, label: "email"),
            CustomTextField(controller: provider.password, label: "password"),
            CustomTextField(controller: provider.age, label: "age"),
            CustomTextField(controller: provider.weight, label: "weight"),
            CustomElevatedButton()



          ],
        ),
      ),
    );
  }
}

class CustomTextField extends StatelessWidget {
  final TextEditingController controller; // Dışarıdan gelen controller
  final String label; // Dışarıdan gelen labelText

  CustomTextField({required this.controller, required this.label}); // Constructor güncellendi

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child:Padding(
      padding: EdgeInsets.all(0),
      child: TextField(
        controller: controller,
        obscureText: false,
        obscuringCharacter: "●",
        cursorColor: Colors.green.shade600,
        cursorWidth: 2.0,
        style: TextStyle(
          fontSize: 18,
          color: Colors.black87,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          labelText: label, // Dışarıdan gelen label kullanıldı
          labelStyle: TextStyle(color: Colors.green.shade700),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade400, width: 2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade600, width: 2.5),
          ),
          filled: true,
          fillColor: Colors.green.shade50,
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      )
    );
  }
}

class CustomElevatedButton extends StatelessWidget {

  @override
  Widget build(BuildContext context) {
    var provider = Provider.of<AppProvider>(context, listen: false);
    return ElevatedButton(
        onPressed: () {
          provider.RegisterButton(context);
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green.shade700, // Butonun ana arka plan rengi
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16), // Yuvarlak köşe
          ),
          padding: EdgeInsets.symmetric(horizontal: 30, vertical: 15), // Butonun içindeki boşluklar
          side: BorderSide(color: Colors.grey.shade400, width: 2), // Buton kenarına çizgi
        ),
        child: CustomText(text:"Register", fontSize: 20, letterSpacing: 5, shadow: false,color:  Colors.white)
    );
  }
}

class CustomText extends StatelessWidget {
  final String text;
  final Color color;
  final double fontSize;
  final double letterSpacing;
  final bool shadow;
  final FontWeight? fontWeight; // fontWeight opsiyonel (nullable)

  const CustomText({
    Key? key,
    required this.text,
    this.color = Colors.black,  // Varsayılan renk
    this.fontSize = 20.0,       // Varsayılan font boyutu
    this.letterSpacing = 10.0,  // Varsayılan harfler arası boşluk
    this.shadow = false,        // Varsayılan gölge yok
    this.fontWeight,            // fontWeight opsiyonel
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: fontWeight ?? FontWeight.normal, // Varsayılan olarak FontWeight.bold
        letterSpacing: letterSpacing,
        shadows: shadow
            ? [
          Shadow(
            blurRadius: 1.0,
            color: Colors.black.withOpacity(1),
            offset: Offset(1.0, 0.0),
          ),
        ]
            : [], // Eğer 'shadow' false ise boş liste döndürülür
      ),
    );
  }
}

class CustomList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    var provider = Provider.of<AppProvider>(context);

    // _currentUser tek bir UserEntry'yi tutar
    final UserEntry? userEntry = provider.currentUser;

    return Scaffold(
      backgroundColor: Colors.green.shade50,
      body: userEntry == null
          ? Center(
        child: Text(
          "Kullanıcı bulunamadı!",
          style: TextStyle(fontSize: 18, color: Colors.grey.shade700),
        ),
      )
          : Center( // İçeriği tam ortalamak için Center widget'ı ekledik
        child: Card(
          margin: EdgeInsets.symmetric(vertical: 16, horizontal: 30),
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          color: Colors.white,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 200, vertical: 40),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center, // Yatayda ortalamak
              crossAxisAlignment: CrossAxisAlignment.center, // Dikeyde ortalamak
              children: [
                Text(
                  'Name: ${userEntry.name}',
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
                ),
                SizedBox(height: 10),
                Text(
                  'Surname: ${userEntry.surname}',
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
                ),
                SizedBox(height: 10),
                Text(
                  'Email: ${userEntry.email}',
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
                ),
                SizedBox(height: 10),
                Text(
                  'Password: ${userEntry.password}',
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
                ),
                SizedBox(height: 10),
                Text(
                  'Age: ${userEntry.age}',
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
                ),
                SizedBox(height: 10),
                Text(
                  'Weight: ${userEntry.weight}',
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


