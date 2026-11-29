import 'package:home_widget/home_widget.dart';

/// Schreibt Daten für das Android-Homescreen-Widget (NextDoseWidgetProvider.kt).
class HomeWidgetService {
  const HomeWidgetService._();

  static Future<void> update({
    required String title,
    required String subtitle,
    required String progress,
    required int color,
  }) async {
    await HomeWidget.saveWidgetData<String>('next_title', title);
    await HomeWidget.saveWidgetData<String>('next_subtitle', subtitle);
    await HomeWidget.saveWidgetData<String>('progress', progress);
    await HomeWidget.saveWidgetData<String>('color', '#${color.toRadixString(16).padLeft(8, '0')}');
    await HomeWidget.updateWidget(androidName: 'NextDoseWidgetProvider');
  }
}
