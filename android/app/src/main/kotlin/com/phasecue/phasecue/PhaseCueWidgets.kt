package com.phasecue.phasecue

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray
import org.json.JSONObject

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
            uriString?.let { Uri.parse(it) }
        )
}

class PhaseCueTop5WidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val data = PhaseCueWidgetData.load(context)
        val strings = data?.optJSONObject("strings")
        val top5 = data?.optJSONArray("top5") ?: JSONArray()

        val rowIds = intArrayOf(R.id.row_1, R.id.row_2, R.id.row_3, R.id.row_4, R.id.row_5)
        val serialIds = intArrayOf(R.id.tv_s1, R.id.tv_s2, R.id.tv_s3, R.id.tv_s4, R.id.tv_s5)
        val nameIds = intArrayOf(R.id.tv_n1, R.id.tv_n2, R.id.tv_n3, R.id.tv_n4, R.id.tv_n5)
        val dateIds = intArrayOf(R.id.tv_d1, R.id.tv_d2, R.id.tv_d3, R.id.tv_d4, R.id.tv_d5)
        val remIds = intArrayOf(R.id.tv_r1, R.id.tv_r2, R.id.tv_r3, R.id.tv_r4, R.id.tv_r5)

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_top5)
            views.setOnClickPendingIntent(
                R.id.widget_root,
                PhaseCueWidgetData.launchPendingIntent(context, "phasecue://section/myExams")
            )
            views.setTextViewText(
                R.id.tv_top5_title,
                strings?.optString("top5Title", "TOP 5 UPCOMING EXAMS")
                    ?: "TOP 5 UPCOMING EXAMS"
            )

            if (top5.length() == 0) {
                views.setViewVisibility(R.id.tv_top5_empty, View.VISIBLE)
                views.setTextViewText(
                    R.id.tv_top5_empty,
                    strings?.optString(
                        "top5Empty",
                        "Add exams with upcoming dates to populate Top 5."
                    ) ?: "Add exams with upcoming dates to populate Top 5."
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
                        if (examId.isNotEmpty()) {
                            views.setOnClickPendingIntent(
                                rowIds[i],
                                PhaseCueWidgetData.launchPendingIntent(context, "phasecue://exam/$examId")
                            )
                        }
                        views.setTextViewText(serialIds[i], item.optString("serial", "0${i + 1}"))
                        views.setTextViewText(nameIds[i], item.optString("name", ""))
                        val sub = "${item.optString("dateText", "")} • ${item.optString("statusLabel", "")}"
                        views.setTextViewText(dateIds[i], sub)
                        views.setTextViewText(remIds[i], item.optString("daysText", ""))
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
        appWidgetIds: IntArray
    ) {
        val data = PhaseCueWidgetData.load(context)
        val strings = data?.optJSONObject("strings")
        val next = data?.optJSONObject("nextExam")

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_countdown)
            val nextId = if (next != null && next.optBoolean("hasExam", false)) next.optString("id", "") else ""
            views.setOnClickPendingIntent(
                R.id.widget_countdown_root,
                PhaseCueWidgetData.launchPendingIntent(
                    context,
                    if (nextId.isNotEmpty()) "phasecue://exam/$nextId" else "phasecue://section/myExams"
                )
            )
            views.setTextViewText(
                R.id.tv_cd_label,
                strings?.optString("nextExamCountdown", "Next Examination Countdown")
                    ?: "PhaseCue"
            )
            if (next != null && next.optBoolean("hasExam", false)) {
                val daysLeft = next.optInt("daysLeft", 0)
                views.setTextViewText(R.id.tv_cd_exam, next.optString("name", ""))
                views.setTextViewText(R.id.tv_cd_days, daysLeft.toString())
                views.setTextViewText(
                    R.id.tv_cd_units,
                    if (daysLeft == 0) {
                        strings?.optString("today", "Today") ?: "Today"
                    } else {
                        strings?.optString("daysLeft", "Days Left") ?: "Days Left"
                    }
                )
                views.setTextViewText(R.id.tv_cd_date, next.optString("dateText", ""))
            } else {
                views.setTextViewText(
                    R.id.tv_cd_exam,
                    strings?.optString("noExamsYet", "No Exams Added Yet")
                        ?: "No Exams Added Yet"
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
        appWidgetIds: IntArray
    ) {
        val data = PhaseCueWidgetData.load(context)
        val strings = data?.optJSONObject("strings")
        val counts = data?.optJSONObject("statusCounts")
        val top5 = data?.optJSONArray("top5") ?: JSONArray()

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_calendar)
            views.setOnClickPendingIntent(
                R.id.widget_calendar_root,
                PhaseCueWidgetData.launchPendingIntent(context, "phasecue://section/calendar")
            )
            views.setTextViewText(
                R.id.tv_cal_title,
                strings?.optString("examCalendar", "Exam Calendar") ?: "Exam Calendar"
            )
            val total = counts?.optInt("total", 0) ?: 0
            val upcoming = counts?.optInt("upcoming", 0) ?: 0
            val ongoing = counts?.optInt("ongoing", 0) ?: 0
            val totalLbl = strings?.optString("totalExams", "Total") ?: "Total"
            val upcomingLbl = strings?.optString("upcomingExams", "Upcoming") ?: "Upcoming"
            val ongoingLbl = strings?.optString("ongoingExams", "Ongoing") ?: "Ongoing"
            views.setTextViewText(
                R.id.tv_cal_counts,
                "$totalLbl: $total • $upcomingLbl: $upcoming • $ongoingLbl: $ongoing"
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
                }
            )
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}

class PhaseCueProgressWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val data = PhaseCueWidgetData.load(context)
        val strings = data?.optJSONObject("strings")
        val prog = data?.optJSONObject("stageProgress")

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_progress)
            val progId = if (prog != null && prog.optBoolean("hasExam", false)) prog.optString("examId", "") else ""
            views.setOnClickPendingIntent(
                R.id.widget_progress_root,
                PhaseCueWidgetData.launchPendingIntent(
                    context,
                    if (progId.isNotEmpty()) "phasecue://exam/$progId" else "phasecue://section/myExams"
                )
            )
            views.setTextViewText(
                R.id.tv_prog_title,
                strings?.optString("overallProgress", "Overall Progress") ?: "Overall Progress"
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
                        ?: "No Exams Added Yet"
                )
                views.setTextViewText(R.id.tv_prog_percent, "0% (0/0)")
                views.setProgressBar(R.id.pb_prog, 100, 0, false)
                views.setTextViewText(R.id.tv_prog_next_stage, "")
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
