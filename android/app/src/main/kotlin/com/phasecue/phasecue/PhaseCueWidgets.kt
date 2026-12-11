package com.phasecue.phasecue

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.res.Configuration
import android.graphics.Color
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import java.util.TimeZone
import java.util.concurrent.TimeUnit

internal data class PhaseCueWidgetPalette(
    val isDark: Boolean,
    val bgRes: Int,
    val rowBgRes: Int,
    val primaryText: Int,
    val secondaryText: Int,
    val accent: Int,
    val gold: Int,
)

internal object PhaseCueWidgetData {
    fun load(context: Context): JSONObject? {
        val prefs = HomeWidgetPlugin.getData(context)
        val raw = prefs.getString("phasecue_widget_state", null) ?: return null
        return try {
            JSONObject(raw)
        } catch (_: Exception) {
            null
        }
    }

    fun launchPendingIntent(context: Context, uriString: String? = null) =
        HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            uriString?.let { Uri.parse(it) },
        )

    fun resolvePalette(
        context: Context,
        data: JSONObject?,
        widgetType: String,
    ): PhaseCueWidgetPalette {
        val configs = data?.optJSONObject("widgetConfigByType")
            ?: data?.optJSONObject("widgetConfigs")
        val widgetConfig = configs?.optJSONObject(widgetType)
        val rawTheme = widgetConfig?.optString("themeMode", "")
            ?.takeIf { it.isNotBlank() }
            ?: data?.optString("themeMode", "dark")
            ?: "dark"

        val isDark = when (rawTheme.lowercase()) {
            "light" -> false
            "system" -> {
                val mask = context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
                mask != Configuration.UI_MODE_NIGHT_NO
            }
            else -> true
        }

        val defaultAccent = if (isDark) Color.parseColor("#C6A7FF") else Color.parseColor("#6638E8")
        val parsedAccent = parseHexColorOrNull(widgetConfig?.optString("accentHex", ""))
            ?: defaultAccent

        return if (isDark) {
            PhaseCueWidgetPalette(
                isDark = true,
                bgRes = R.drawable.widget_bg,
                rowBgRes = R.drawable.widget_row_bg,
                primaryText = Color.parseColor("#FFFFFF"),
                secondaryText = Color.parseColor("#9BA7C2"),
                accent = parsedAccent,
                gold = Color.parseColor("#F4C45E"),
            )
        } else {
            PhaseCueWidgetPalette(
                isDark = false,
                bgRes = R.drawable.widget_bg_light,
                rowBgRes = R.drawable.widget_row_bg_light,
                primaryText = Color.parseColor("#111827"),
                secondaryText = Color.parseColor("#52607A"),
                accent = parsedAccent,
                gold = Color.parseColor("#9D6A00"),
            )
        }
    }

    /**
     * Recomputes calendar-day difference in local wall-clock dates so counts stay
     * accurate past midnight even when the OS updates the widget without opening the app.
     */
    fun computeDaysLeft(isoDate: String?): Int? {
        if (isoDate.isNullOrBlank() || isoDate.length < 10) return null
        val parts = isoDate.substring(0, 10).split("-")
        if (parts.size != 3) return null
        val year = parts[0].toIntOrNull() ?: return null
        val month = parts[1].toIntOrNull() ?: return null
        val day = parts[2].toIntOrNull() ?: return null
        if (month !in 1..12 || day !in 1..31) return null

        val localNow = Calendar.getInstance()
        val utcToday = Calendar.getInstance(TimeZone.getTimeZone("UTC")).apply {
            clear()
            set(
                localNow.get(Calendar.YEAR),
                localNow.get(Calendar.MONTH),
                localNow.get(Calendar.DAY_OF_MONTH),
                0,
                0,
                0,
            )
            set(Calendar.MILLISECOND, 0)
        }
        val utcTarget = Calendar.getInstance(TimeZone.getTimeZone("UTC")).apply {
            clear()
            set(year, month - 1, day, 0, 0, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val diffMillis = utcTarget.timeInMillis - utcToday.timeInMillis
        return TimeUnit.MILLISECONDS.toDays(diffMillis).toInt()
    }

    fun formatCompactDays(
        daysLeft: Int?,
        fallback: String,
        strings: JSONObject?,
    ): String {
        if (daysLeft == null) return fallback
        if (daysLeft == 0) return strings?.optString("today", "Today") ?: "Today"
        if (daysLeft < 0) return strings?.optString("pastLabel", "Past") ?: "Past"
        val unit = strings?.optString("dayUnitShort", "d") ?: "d"
        return "$daysLeft$unit"
    }

    private fun parseHexColorOrNull(raw: String?): Int? {
        val hex = raw?.trim()?.removePrefix("#") ?: return null
        if (hex.length != 6 && hex.length != 8) return null
        return try {
            val normalized = if (hex.length == 6) "#FF$hex" else "#$hex"
            Color.parseColor(normalized)
        } catch (_: Exception) {
            null
        }
    }
}

class PhaseCueTop5WidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val data = PhaseCueWidgetData.load(context)
        val strings = data?.optJSONObject("strings")
        val top5 = data?.optJSONArray("top5") ?: JSONArray()
        val palette = PhaseCueWidgetData.resolvePalette(context, data, "top5")

        val rowIds = intArrayOf(R.id.row_1, R.id.row_2, R.id.row_3, R.id.row_4, R.id.row_5)
        val serialIds = intArrayOf(R.id.tv_s1, R.id.tv_s2, R.id.tv_s3, R.id.tv_s4, R.id.tv_s5)
        val nameIds = intArrayOf(R.id.tv_n1, R.id.tv_n2, R.id.tv_n3, R.id.tv_n4, R.id.tv_n5)
        val dateIds = intArrayOf(R.id.tv_d1, R.id.tv_d2, R.id.tv_d3, R.id.tv_d4, R.id.tv_d5)
        val remIds = intArrayOf(R.id.tv_r1, R.id.tv_r2, R.id.tv_r3, R.id.tv_r4, R.id.tv_r5)

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_top5)
            views.setInt(R.id.widget_root, "setBackgroundResource", palette.bgRes)
            views.setInt(R.id.iv_top5_icon, "setColorFilter", palette.gold)
            views.setTextColor(R.id.tv_top5_title, palette.primaryText)
            views.setTextColor(R.id.tv_top5_empty, palette.secondaryText)

            views.setOnClickPendingIntent(
                R.id.widget_root,
                PhaseCueWidgetData.launchPendingIntent(context, "phasecue://section/myExams"),
            )
            views.setTextViewText(
                R.id.tv_top5_title,
                strings?.optString("top5Title", "TOP 5 UPCOMING EXAMS")
                    ?: "TOP 5 UPCOMING EXAMS",
            )

            if (top5.length() == 0) {
                views.setViewVisibility(R.id.tv_top5_empty, View.VISIBLE)
                views.setTextViewText(
                    R.id.tv_top5_empty,
                    strings?.optString(
                        "top5Empty",
                        "Add exams with upcoming dates to populate Top 5.",
                    ) ?: "Add exams with upcoming dates to populate Top 5.",
                )
                for (id in rowIds) {
                    views.setViewVisibility(id, View.GONE)
                }
            } else {
                views.setViewVisibility(R.id.tv_top5_empty, View.GONE)
                for (i in 0 until 5) {
                    if (i < top5.length()) {
                        val item = top5.getJSONObject(i)
                        val examId = item.optString("id", "")
                        views.setViewVisibility(rowIds[i], View.VISIBLE)
                        views.setInt(rowIds[i], "setBackgroundResource", palette.rowBgRes)
                        views.setTextColor(nameIds[i], palette.primaryText)
                        views.setTextColor(dateIds[i], palette.secondaryText)
                        views.setTextColor(remIds[i], if (i == 0) palette.gold else palette.accent)

                        if (examId.isNotEmpty()) {
                            views.setOnClickPendingIntent(
                                rowIds[i],
                                PhaseCueWidgetData.launchPendingIntent(context, "phasecue://exam/$examId"),
                            )
                        }
                        views.setTextViewText(serialIds[i], item.optString("serial", "0${i + 1}"))
                        views.setTextViewText(nameIds[i], item.optString("name", ""))
                        val sub = "${item.optString("dateText", "")} • ${item.optString("statusLabel", "")}"
                        views.setTextViewText(dateIds[i], sub)
                        val computedDays = PhaseCueWidgetData.computeDaysLeft(item.optString("examDateIso", ""))
                        val formattedDays = PhaseCueWidgetData.formatCompactDays(
                            computedDays,
                            item.optString("daysText", ""),
                            strings,
                        )
                        views.setTextViewText(remIds[i], formattedDays)
                    } else {
                        views.setViewVisibility(rowIds[i], View.GONE)
                    }
                }
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}

class PhaseCueCountdownWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val data = PhaseCueWidgetData.load(context)
        val strings = data?.optJSONObject("strings")
        val next = data?.optJSONObject("nextExam")
        val palette = PhaseCueWidgetData.resolvePalette(context, data, "countdown")

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_countdown)
            views.setInt(R.id.widget_countdown_root, "setBackgroundResource", palette.bgRes)
            views.setTextColor(R.id.tv_cd_label, palette.accent)
            views.setTextColor(R.id.tv_cd_exam, palette.primaryText)
            views.setTextColor(R.id.tv_cd_days, palette.accent)
            views.setTextColor(R.id.tv_cd_units, palette.gold)
            views.setTextColor(R.id.tv_cd_date, palette.secondaryText)

            val nextId = if (next != null && next.optBoolean("hasExam", false)) next.optString("id", "") else ""
            views.setOnClickPendingIntent(
                R.id.widget_countdown_root,
                PhaseCueWidgetData.launchPendingIntent(
                    context,
                    if (nextId.isNotEmpty()) "phasecue://exam/$nextId" else "phasecue://section/myExams",
                ),
            )
            views.setTextViewText(
                R.id.tv_cd_label,
                strings?.optString("nextExamCountdown", "Next Examination Countdown")
                    ?: "PhaseCue",
            )
            if (next != null && next.optBoolean("hasExam", false)) {
                val computedDays = PhaseCueWidgetData.computeDaysLeft(next.optString("examDateIso", ""))
                    ?: next.optInt("daysLeft", 0)
                val displayDays = maxOf(0, computedDays)
                views.setTextViewText(R.id.tv_cd_exam, next.optString("name", ""))
                views.setTextViewText(R.id.tv_cd_days, displayDays.toString())
                views.setTextViewText(
                    R.id.tv_cd_units,
                    if (computedDays < 0) {
                        strings?.optString("pastLabel", "Past") ?: "Past"
                    } else if (computedDays == 0) {
                        strings?.optString("today", "Today") ?: "Today"
                    } else {
                        strings?.optString("daysLeft", "Days Left") ?: "Days Left"
                    },
                )
                views.setTextViewText(R.id.tv_cd_date, next.optString("dateText", ""))
            } else {
                views.setTextViewText(
                    R.id.tv_cd_exam,
                    strings?.optString("noExamsYet", "No Exams Added Yet")
                        ?: "No Exams Added Yet",
                )
                views.setTextViewText(R.id.tv_cd_days, "--")
                views.setTextViewText(R.id.tv_cd_units, "PhaseCue")
                views.setTextViewText(R.id.tv_cd_date, "")
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}

class PhaseCueCalendarWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val data = PhaseCueWidgetData.load(context)
        val strings = data?.optJSONObject("strings")
        val counts = data?.optJSONObject("statusCounts")
        val top5 = data?.optJSONArray("top5") ?: JSONArray()
        val palette = PhaseCueWidgetData.resolvePalette(context, data, "calendar")

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_calendar)
            views.setInt(R.id.widget_calendar_root, "setBackgroundResource", palette.bgRes)
            views.setTextColor(R.id.tv_cal_title, palette.accent)
            views.setTextColor(R.id.tv_cal_counts, palette.primaryText)
            views.setTextColor(R.id.tv_cal_next, palette.secondaryText)

            views.setOnClickPendingIntent(
                R.id.widget_calendar_root,
                PhaseCueWidgetData.launchPendingIntent(context, "phasecue://section/calendar"),
            )
            views.setTextViewText(
                R.id.tv_cal_title,
                strings?.optString("examCalendar", "Exam Calendar") ?: "Exam Calendar",
            )
            val total = counts?.optInt("total", 0) ?: 0
            val upcoming = counts?.optInt("upcoming", 0) ?: 0
            val ongoing = counts?.optInt("ongoing", 0) ?: 0
            val totalLbl = strings?.optString("totalExams", "Total") ?: "Total"
            val upcomingLbl = strings?.optString("upcomingExams", "Upcoming") ?: "Upcoming"
            val ongoingLbl = strings?.optString("ongoingExams", "Ongoing") ?: "Ongoing"
            views.setTextViewText(
                R.id.tv_cal_counts,
                "$totalLbl: $total • $upcomingLbl: $upcoming • $ongoingLbl: $ongoing",
            )
            val sb = StringBuilder()
            for (i in 0 until minOf(3, top5.length())) {
                val item = top5.getJSONObject(i)
                if (i > 0) sb.append("\n")
                sb.append("• ").append(item.optString("name", ""))
                    .append(" (").append(item.optString("dateText", "")).append(")")
            }
            views.setTextViewText(
                R.id.tv_cal_next,
                if (sb.isEmpty()) {
                    strings?.optString("top5Empty", "No upcoming exams") ?: "No upcoming exams"
                } else {
                    sb.toString()
                },
            )
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}

class PhaseCueProgressWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val data = PhaseCueWidgetData.load(context)
        val strings = data?.optJSONObject("strings")
        val prog = data?.optJSONObject("stageProgress")
        val palette = PhaseCueWidgetData.resolvePalette(context, data, "progress")

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_progress)
            views.setInt(R.id.widget_progress_root, "setBackgroundResource", palette.bgRes)
            views.setTextColor(R.id.tv_prog_title, palette.accent)
            views.setTextColor(R.id.tv_prog_exam, palette.primaryText)
            views.setTextColor(R.id.tv_prog_percent, palette.gold)
            views.setTextColor(R.id.tv_prog_next_stage, palette.secondaryText)

            val progId = if (prog != null && prog.optBoolean("hasExam", false)) prog.optString("examId", "") else ""
            views.setOnClickPendingIntent(
                R.id.widget_progress_root,
                PhaseCueWidgetData.launchPendingIntent(
                    context,
                    if (progId.isNotEmpty()) "phasecue://exam/$progId" else "phasecue://section/myExams",
                ),
            )
            views.setTextViewText(
                R.id.tv_prog_title,
                strings?.optString("overallProgress", "Overall Progress") ?: "Overall Progress",
            )
            if (prog != null && prog.optBoolean("hasExam", false)) {
                val pct = prog.optInt("percent", 0)
                val done = prog.optInt("completedCount", 0)
                val total = prog.optInt("totalCount", 0)
                views.setTextViewText(R.id.tv_prog_exam, prog.optString("examName", ""))
                views.setTextViewText(R.id.tv_prog_percent, "$pct% ($done/$total)")
                views.setProgressBar(R.id.pb_prog, 100, pct, false)
                views.setTextViewText(R.id.tv_prog_next_stage, prog.optString("nextStageName", ""))
            } else {
                views.setTextViewText(
                    R.id.tv_prog_exam,
                    strings?.optString("noExamsYet", "No Exams Added Yet")
                        ?: "No Exams Added Yet",
                )
                views.setTextViewText(R.id.tv_prog_percent, "0% (0/0)")
                views.setProgressBar(R.id.pb_prog, 100, 0, false)
                views.setTextViewText(R.id.tv_prog_next_stage, "")
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
