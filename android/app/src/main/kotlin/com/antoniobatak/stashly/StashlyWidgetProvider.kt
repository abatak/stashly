package com.antoniobatak.stashly

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.RemoteViews

/**
 * The home-screen widget: a search bar that opens Search and a button that
 * opens Quick add. It shows no data, so it never needs updating; both open
 * the app through its stashly:// links.
 */
class StashlyWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.stashly_widget)
            views.setOnClickPendingIntent(
                R.id.widget_search,
                open(context, "stashly://open/search", 1),
            )
            views.setOnClickPendingIntent(
                R.id.widget_stash,
                open(context, "stashly://open/stash", 2),
            )
            views.setOnClickPendingIntent(
                R.id.widget_root,
                open(context, "stashly://open/", 3),
            )
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    private fun open(context: Context, link: String, requestCode: Int): PendingIntent {
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(link))
            .setPackage(context.packageName)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }
}
