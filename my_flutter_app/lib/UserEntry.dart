import 'dart:convert';

class UserEntry {
  final String name;
  final String surname;
  final String email;
  final String password;
  final int age;      // Sayı olarak saklanmalı
  final double weight; // Sayı olarak saklanmalı

  UserEntry({
    required this.name,
    required this.surname,
    required this.email,
    required this.password,
    required this.age,
    required this.weight,
  });

  /// **Nesneyi JSON formatına uygun `Map<String, dynamic>` formatına çevir**
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'surname': surname,
      'email': email,
      'password': password,
      'age': age,       // int olarak saklanıyor
      'weight': weight, // double olarak saklanıyor
    };
  }

  /// **JSON string olarak almak için `toJson()` metodu**
  String toJson() => jsonEncode(toMap());

  /// **JSON'dan `UserEntry` nesnesine çevirme**
  factory UserEntry.fromMap(Map<String, dynamic> map) {
    return UserEntry(
      name: map['name'] ?? '',
      surname: map['surname'] ?? '',
      email: map['email'] ?? '',
      password: map['password'] ?? '',
      age: (map['age'] is int) ? map['age'] : int.tryParse(map['age'].toString()) ?? 0,
      weight: (map['weight'] is double) ? map['weight'] : double.tryParse(map['weight'].toString()) ?? 0.0,
    );
  }

  /// **JSON string'den `UserEntry` nesnesine çevirme**
  factory UserEntry.fromJson(String source) => UserEntry.fromMap(jsonDecode(source));
}

