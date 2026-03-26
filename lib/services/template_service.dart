import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/template_model.dart';

class TemplateService {
  static const String _templatesKey = 'templates';
  static const String _lastUsedKey = 'last_used_';

  Future<void> saveTemplate(TemplateModel template) async {
    final prefs = await SharedPreferences.getInstance();
    final templatesJson = prefs.getString(_templatesKey) ?? '[]';
    
    List<dynamic> templatesList = json.decode(templatesJson);
    
    final existingIndex = templatesList.indexWhere(
      (t) => t['id'] == template.id,
    );
    
    final templateJson = template.toJson();
    
    if (existingIndex != -1) {
      templatesList[existingIndex] = templateJson;
    } else {
      templatesList.add(templateJson);
    }
    
    await prefs.setString(_templatesKey, json.encode(templatesList));
  }

  Future<List<TemplateModel>> getTemplates() async {
    final prefs = await SharedPreferences.getInstance();
    final templatesJson = prefs.getString(_templatesKey) ?? '[]';
    
    try {
      List<dynamic> templatesList = json.decode(templatesJson);
      return templatesList
          .map((template) => TemplateModel.fromJson(template))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> deleteTemplate(String templateId) async {
    final prefs = await SharedPreferences.getInstance();
    final templatesJson = prefs.getString(_templatesKey) ?? '[]';
    
    List<dynamic> templatesList = json.decode(templatesJson);
    templatesList.removeWhere((t) => t['id'] == templateId);
    
    await prefs.setString(_templatesKey, json.encode(templatesList));
    
    await prefs.remove(_lastUsedKey + templateId);
  }

  Future<DateTime?> getLastUsed(String templateId) async {
    final prefs = await SharedPreferences.getInstance();
    final lastUsedString = prefs.getString(_lastUsedKey + templateId);
    
    if (lastUsedString != null) {
      try {
        return DateTime.parse(lastUsedString);
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  Future<void> updateLastUsed(String templateId) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    
    await prefs.setString(_lastUsedKey + templateId, now.toIso8601String());
    
    final templates = await getTemplates();
    final templateIndex = templates.indexWhere((t) => t.id == templateId);
    
    if (templateIndex != -1) {
      templates[templateIndex] = templates[templateIndex].copyWith(lastUsed: now);
      await saveTemplate(templates[templateIndex]);
    }
  }

  Future<bool> wasUsedRecently(String templateId, {int hours = 24}) async {
    final lastUsed = await getLastUsed(templateId);
    if (lastUsed == null) return false;
    
    final now = DateTime.now();
    final difference = now.difference(lastUsed);
    
    return difference.inHours < hours;
  }

  String generateTemplateId() {
    return DateTime.now().millisecondsSinceEpoch.toString();
  }
}
