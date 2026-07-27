import 'dart:convert';
import 'package:flutter/services.dart';

class LessonService {
  static Future<Map<String, dynamic>> loadLesson(
      String fileName) async {
    final String data =
        await rootBundle.loadString(
            'assets/lessons/$fileName');

    return json.decode(data);
  }
}