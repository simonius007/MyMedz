package de.mymedz.mymedz

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/** Homescreen-Widget: zeigt die nächste Einnahme und den Tagesfortschritt. */
class NextDoseWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { id ->
            val views = RemoteViews(context.packageName, R.layout.next_dose_widget).apply {
                setTextViewText(R.id.widget_title, widgetData.getString("next_title", "MyMedz"))
                setTextViewText(R.id.widget_subtitle, widgetData.getString("next_subtitle", "Öffne die App"))
                setTextViewText(R.id.widget_progress, widgetData.getString("progress", ""))
                val color = try {
                    Color.parseColor(widgetData.getString("color", "#ff0b6e6c"))
                } catch (e: Exception) {
                    Color.parseColor("#ff0b6e6c")
                }
                setInt(R.id.widget_dot, "setColorFilter", color)
                val pending = HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)
                setOnClickPendingIntent(R.id.widget_root, pending)
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
