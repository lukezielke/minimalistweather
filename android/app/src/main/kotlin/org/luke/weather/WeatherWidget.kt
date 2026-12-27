package org.luke.weather

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Typeface
import android.os.Build
import android.os.Bundle
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import android.text.TextUtils
import android.util.SizeF
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject

/** Shows the weather that lib/services/background.dart stores for each hour. */
class WeatherWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val content = readContent(context, widgetData)
        for (id in appWidgetIds) {
            val options = appWidgetManager.getAppWidgetOptions(id)
            appWidgetManager.updateAppWidget(id, createViews(context, options, content))
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = onUpdate(context, appWidgetManager, intArrayOf(appWidgetId))

    private fun createViews(context: Context, options: Bundle, content: Content): RemoteViews {
        fun viewsOf(size: SizeF) =
            RemoteViews(context.packageName, R.layout.weather_widget).apply {
                setImageViewBitmap(android.R.id.background, WidgetPainter(context, content).draw(size))
                setContentDescription(android.R.id.background, content.description)
                setOnClickPendingIntent(
                    android.R.id.background,
                    HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
                )
            }

        if (Build.VERSION.SDK_INT >= 31) {
            @Suppress("DEPRECATION")
            val sizes =
                options.getParcelableArrayList<SizeF>(AppWidgetManager.OPTION_APPWIDGET_SIZES)
            // One for each orientation.
            if (!sizes.isNullOrEmpty()) {
                return RemoteViews(sizes.distinct().take(4).associateWith(::viewsOf))
            }
        }
        val isPortrait =
            context.resources.configuration.orientation == Configuration.ORIENTATION_PORTRAIT
        val width =
            options.getInt(
                if (isPortrait) AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH
                else AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH
            )
        val height =
            options.getInt(
                if (isPortrait) AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT
                else AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT
            )
        return viewsOf(
            if (width > 0 && height > 0) SizeF(width.toFloat(), height.toFloat())
            else SizeF(250f, 110f)
        )
    }

    private fun readContent(context: Context, data: SharedPreferences): Content {
        val json =
            data.getString("content", null)?.let(::JSONObject)
                ?: return Content(city = "", text = context.getString(R.string.widget_empty))
        val now = System.currentTimeMillis()
        val hours = json.getJSONArray("hours")
        val hour =
            (0 until hours.length()).map(hours::getJSONObject).lastOrNull { it.getLong("from") <= now }
        val city = json.getString("city")
        if (hour == null || now >= json.getLong("expires")) {
            return Content(city = city, text = json.getString("expired_text"))
        }
        return Content(
            city = city,
            text = hour.getString("text"),
            shortText = hour.getString("short_text"),
            temperature = hour.getString("temperature"),
            background = hour.getInt("background"),
            color = hour.getInt("color"),
            secondaryColor = hour.getInt("secondary_color"),
        )
    }
}

/** The colours are those of a cloudy day, unless there is weather. */
private class Content(
    val city: String,
    val text: String,
    val shortText: String = text,
    /** Null if the forecast is too old. */
    val temperature: String? = null,
    val background: Int = 0xffd6d5d1.toInt(),
    val color: Int = 0xff232524.toInt(),
    val secondaryColor: Int = 0xff4c4f4c.toInt(),
) {
    val description
        get() = listOfNotNull(city.ifEmpty { null }, temperature, text).joinToString(", ")
}

private class WidgetPainter(private val context: Context, private val content: Content) {
    private val metrics = context.resources.displayMetrics

    private fun dp(value: Float) = value * metrics.density

    /** Texts follow the font size of the phone, but only so far that they fit. */
    private fun sp(value: Float) =
        dp(value) * context.resources.configuration.fontScale.coerceIn(0.85f, 1.3f)

    fun draw(size: SizeF): Bitmap {
        val width = dp(size.width).toInt().coerceIn(1, metrics.widthPixels.coerceAtLeast(metrics.heightPixels))
        val height = dp(size.height).toInt().coerceIn(1, metrics.widthPixels.coerceAtLeast(metrics.heightPixels))
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        val radius =
            if (Build.VERSION.SDK_INT >= 31) {
                context.resources.getDimension(android.R.dimen.system_app_widget_background_radius)
            } else {
                dp(20f)
            }
        canvas.drawRoundRect(
            0f, 0f, width.toFloat(), height.toFloat(), radius, radius,
            Paint(Paint.ANTI_ALIAS_FLAG).apply { color = content.background },
        )

        val padding = dp(if (size.height < 90) 12f else 18f)
        canvas.translate(padding, padding)
        val innerWidth = width - 2 * padding
        val innerHeight = height - 2 * padding
        when {
            content.temperature == null -> drawMessage(canvas, innerWidth, innerHeight)
            size.width < 200 -> drawSmall(canvas, content.temperature, innerWidth, innerHeight)
            size.height < 150 -> drawWide(canvas, content.temperature, innerWidth, innerHeight)
            else -> drawLarge(canvas, content.temperature, innerWidth, innerHeight)
        }
        return bitmap
    }

    /** The city, and what to do to see its weather. */
    private fun drawMessage(canvas: Canvas, width: Float, height: Float) {
        val city = cityLayout(width)
        val text = textLayout(content.text, content.text, width, height - city.height)
        canvas.draw(city, 0f, 0f)
        canvas.draw(text, 0f, height - text.height)
    }

    /** Only the city and the temperature. */
    private fun drawSmall(canvas: Canvas, temperature: String, width: Float, height: Float) {
        val city = cityLayout(width)
        canvas.draw(city, 0f, 0f)
        val top = city.height + dp(4f)
        drawTemperature(canvas, temperature, width, (height - top).coerceAtMost(dp(80f)), height)
    }

    /** The temperature on the left, and the rest beside it. */
    private fun drawWide(canvas: Canvas, temperature: String, width: Float, height: Float) {
        val digits = height.coerceAtMost(dp(68f))
        val used = drawTemperature(canvas, temperature, width * 0.4f, digits, (height + digits) / 2)
        val left = used + dp(18f)
        val city = cityLayout(width - left)
        val gap = dp(2f)
        val text =
            textLayout(content.text, content.shortText, width - left, height - city.height - gap)
        val top = (height - city.height - gap - text.height) / 2
        canvas.draw(city, left, top)
        canvas.draw(text, left, top + city.height + gap)
    }

    /** From top to bottom, like the first screen of the app. */
    private fun drawLarge(canvas: Canvas, temperature: String, width: Float, height: Float) {
        val city = cityLayout(width)
        canvas.draw(city, 0f, 0f)
        val top = city.height + dp(10f)
        val digits = ((height - top) * 0.42f).coerceAtMost(dp(96f))
        drawTemperature(canvas, temperature, width, digits, top + digits)
        val space = height - top - digits - dp(12f)
        val text = textLayout(content.text, content.shortText, width, space)
        canvas.draw(text, 0f, height - text.height)
    }

    /** Draws digits of this [height] above [bottom] and returns their width. */
    private fun drawTemperature(
        canvas: Canvas,
        temperature: String,
        maxWidth: Float,
        height: Float,
        bottom: Float,
    ): Float {
        val paint = paintOf(100f, content.color, weight = 300)
        paint.letterSpacing = -0.03f
        val bounds = android.graphics.Rect()
        // All digits have about the height of a zero.
        paint.getTextBounds("0", 0, 1, bounds)
        val byHeight = 100f * height / bounds.height()
        val byWidth = 100f * maxWidth / paint.measureText(temperature)
        paint.textSize = minOf(byHeight, byWidth)
        paint.getTextBounds(temperature, 0, temperature.length, bounds)
        canvas.drawText(temperature, -bounds.left.toFloat(), bottom, paint)
        return bounds.width().toFloat()
    }

    private fun cityLayout(width: Float) =
        layoutOf(content.city, paintOf(sp(15f), content.secondaryColor), width, 1)

    /** As large as possible. Without the second sentence if that doesn't fit. */
    private fun textLayout(text: String, short: String, width: Float, height: Float): StaticLayout {
        for (candidate in listOf(text, short)) {
            var size = 22f
            while (size >= 15f) {
                val layout = layoutOf(candidate, paintOf(sp(size), content.color), width)
                if (layout.height <= height) return layout
                size -= 1f
            }
        }
        val paint = paintOf(sp(14f), content.color)
        val lines = (height / layoutOf("0", paint, width).height).toInt()
        return layoutOf(short, paint, width, lines.coerceAtLeast(1))
    }

    private fun layoutOf(
        text: String,
        paint: TextPaint,
        width: Float,
        maxLines: Int = Int.MAX_VALUE,
    ): StaticLayout =
        StaticLayout.Builder.obtain(text, 0, text.length, paint, width.toInt().coerceAtLeast(1))
            .setAlignment(Layout.Alignment.ALIGN_NORMAL)
            .setLineSpacing(0f, 1.05f)
            .setIncludePad(false)
            .setMaxLines(maxLines)
            .setEllipsize(TextUtils.TruncateAt.END)
            .build()

    private fun Canvas.draw(layout: StaticLayout, x: Float, y: Float) {
        save()
        translate(x, y)
        layout.draw(this)
        restore()
    }

    private fun paintOf(size: Float, color: Int, weight: Int = 400) =
        TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = size
            this.color = color
            typeface = typefaceOf(context, weight)
        }

    private companion object {
        const val FONT = "flutter_assets/assets/fonts/Newsreader.ttf"
        val typefaces = mutableMapOf<Int, Typeface>()

        fun typefaceOf(context: Context, weight: Int): Typeface =
            typefaces.getOrPut(weight) {
                if (Build.VERSION.SDK_INT < 26) {
                    return@getOrPut Typeface.createFromAsset(context.assets, FONT)
                }
                // The thin digits are large, so they get the finer shapes.
                val opticalSize = if (weight < 400) 72 else 18
                Typeface.Builder(context.assets, FONT)
                    .setFontVariationSettings("'wght' $weight, 'opsz' $opticalSize")
                    .build() ?: Typeface.SERIF
            }
    }
}
