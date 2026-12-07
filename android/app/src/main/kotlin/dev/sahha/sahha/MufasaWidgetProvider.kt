package dev.sahha.sahha

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.widget.RemoteViews

/**
 * Home-screen widget: today's calories left in a ring, the three macros, and two
 * buttons that open the app straight into adding a meal or starting a workout.
 *
 * Two layouts: a wide one for 4x2 and bigger, and a compact one for small or
 * square cells. The choice follows the size the launcher reports, and it is
 * rebuilt whenever the user resizes the widget.
 */
class MufasaWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) manager.updateAppWidget(id, build(context, id))
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle
    ) {
        manager.updateAppWidget(appWidgetId, build(context, appWidgetId))
    }

    companion object {
        private const val PREFS = "mufasa_widget"

        fun saveValues(context: Context, values: Map<String, Any?>) {
            val editor = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            for ((key, value) in values) {
                when (value) {
                    is Boolean -> editor.putBoolean(key, value)
                    is Int -> editor.putInt(key, value)
                    is Long -> editor.putLong(key, value)
                    is Number -> editor.putInt(key, value.toInt())
                    else -> editor.putString(key, value?.toString() ?: "")
                }
            }
            editor.apply()
        }

        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, MufasaWidgetProvider::class.java)
            )
            for (id in ids) manager.updateAppWidget(id, build(context, id))
        }

        private fun isCompact(context: Context, id: Int): Boolean {
            val manager = AppWidgetManager.getInstance(context)
            val options = manager.getAppWidgetOptions(id)
            val width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH)
            val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT)
            if (width <= 0 && height <= 0) return false
            return width < 250 || height < 150
        }

        private fun build(context: Context, id: Int): RemoteViews {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val res = context.resources
            val compact = isCompact(context, id)
            val layout = if (compact) R.layout.widget_mufasa_small else R.layout.widget_mufasa
            val views = RemoteViews(context.packageName, layout)

            views.setTextViewText(R.id.widget_name, prefs.getString("appName", "Mufasa"))
            views.setTextViewText(R.id.widget_left, prefs.getInt("left", 0).toString())
            views.setTextViewText(
                R.id.widget_left_label,
                (prefs.getString("leftLabel", "") ?: "")
            )
            views.setTextViewText(
                R.id.widget_sub,
                "${prefs.getInt("eaten", 0)} / ${prefs.getInt("goal", 0)}" +
                    (if (compact) "" else " " + (prefs.getString("kcalLabel", "") ?: ""))
            )

            val goal = prefs.getInt("goal", 0)
            val eaten = prefs.getInt("eaten", 0)
            val ratio = if (goal <= 0) 0f else (eaten.toFloat() / goal).coerceIn(0f, 1f)
            views.setImageViewBitmap(
                R.id.widget_ring,
                ring(
                    context, ratio,
                    res.getColor(R.color.widget_primary, null),
                    res.getColor(R.color.widget_track, null),
                    if (compact) 96 else 160
                )
            )

            macro(views, R.id.macro_p_label, R.id.macro_p_value,
                (prefs.getString("proteinLabel", "") ?: ""),
                prefs.getInt("protein", 0), prefs.getInt("proteinGoal", 0))
            macro(views, R.id.macro_c_label, R.id.macro_c_value,
                (prefs.getString("carbsLabel", "") ?: ""),
                prefs.getInt("carbs", 0), prefs.getInt("carbsGoal", 0))
            macro(views, R.id.macro_f_label, R.id.macro_f_value,
                (prefs.getString("fatLabel", "") ?: ""),
                prefs.getInt("fat", 0), prefs.getInt("fatGoal", 0))

            if (!compact) {
                val maxP = if (prefs.getInt("proteinGoal", 0) <= 0) 1 else prefs.getInt("proteinGoal", 0)
                views.setInt(R.id.macro_p_bar, "setMax", maxP)
                views.setInt(R.id.macro_p_bar, "setProgress", prefs.getInt("protein", 0).coerceIn(0, maxP))
                val maxC = if (prefs.getInt("carbsGoal", 0) <= 0) 1 else prefs.getInt("carbsGoal", 0)
                views.setInt(R.id.macro_c_bar, "setMax", maxC)
                views.setInt(R.id.macro_c_bar, "setProgress", prefs.getInt("carbs", 0).coerceIn(0, maxC))
                val maxF = if (prefs.getInt("fatGoal", 0) <= 0) 1 else prefs.getInt("fatGoal", 0)
                views.setInt(R.id.macro_f_bar, "setMax", maxF)
                views.setInt(R.id.macro_f_bar, "setProgress", prefs.getInt("fat", 0).coerceIn(0, maxF))

                views.setTextViewText(R.id.widget_add_meal, (prefs.getString("addMeal", "") ?: ""))
                views.setTextColor(R.id.widget_add_meal, res.getColor(R.color.widget_on_primary, null))
                views.setOnClickPendingIntent(
                    R.id.widget_add_meal,
                    open(context, MainActivity.ACTION_ADD_MEAL, 11)
                )
                views.setTextViewText(
                    R.id.widget_start_workout,
                    (prefs.getString("workout", "") ?: "")
                )
                views.setTextColor(R.id.widget_start_workout, res.getColor(R.color.widget_ink, null))
                views.setOnClickPendingIntent(
                    R.id.widget_start_workout,
                    open(context, MainActivity.ACTION_START_WORKOUT, 12)
                )
            }
            views.setOnClickPendingIntent(R.id.widget_root, open(context, null, 13))
            return views
        }

        private fun macro(
            views: RemoteViews,
            labelId: Int,
            valueId: Int,
            label: String,
            value: Int,
            goal: Int
        ) {
            views.setTextViewText(labelId, label)
            views.setTextViewText(valueId, "$value / $goal")
        }

        private fun ring(
            context: Context,
            ratio: Float,
            color: Int,
            track: Int,
            dp: Int
        ): Bitmap {
            val size = (dp * context.resources.displayMetrics.density).toInt().coerceAtLeast(96)
            val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            val stroke = size * 0.11f
            val inset = stroke / 2f + size * 0.02f
            val box = RectF(inset, inset, size - inset, size - inset)
            val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                style = Paint.Style.STROKE
                strokeWidth = stroke
                strokeCap = Paint.Cap.ROUND
            }
            paint.color = track
            canvas.drawArc(box, 0f, 360f, false, paint)
            if (ratio > 0f) {
                paint.color = color
                canvas.drawArc(box, -90f, 360f * ratio, false, paint)
            }
            return bitmap
        }

        private fun open(context: Context, action: String?, requestCode: Int): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                this.action = action
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            return PendingIntent.getActivity(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }
    }
}
