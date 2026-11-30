package app.sakina.app

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/** Awbah's tokens, matching the phone's OLED Black, Charcoal Slate & Misty Sage-Teal palette (lib/theme.dart). */
object SK {
    val bg = Color(0xFF000000)
    val plum = Color(0xFF363946)
    val slate = Color(0xFF696773)
    val pearl = Color(0xFFF2F5F5)
    val ink = Color(0xFF000000)
    val lilac = Color(0xFF819595)
    val lilacSoft = Color(0xFFAEC0C0)
    val candle = Color(0xFF819595)
    val text2 = Color(0xD6E8EEEE)
    val text3 = Color(0xFF9C9AA6)

    val plex = FontFamily(
        Font(R.font.plex_extralight, FontWeight.ExtraLight),
        Font(R.font.plex_light, FontWeight.Light),
        Font(R.font.plex_regular, FontWeight.Normal),
        Font(R.font.plex_semibold, FontWeight.SemiBold),
    )
    val dhikr = FontFamily(Font(R.font.uthman))
}

@Composable
fun T(
    text: String,
    size: TextUnit,
    modifier: Modifier = Modifier,
    color: Color = SK.pearl,
    weight: FontWeight = FontWeight.Normal,
    family: FontFamily = SK.plex,
    align: TextAlign = TextAlign.Center,
    lineHeight: TextUnit = TextUnit.Unspecified,
) = BasicText(
    text,
    modifier,
    style = TextStyle(color = color, fontSize = size, fontWeight = weight, fontFamily = family, textAlign = align, lineHeight = lineHeight, textDirection = TextDirection.Rtl),
)

/** The painted sky: the orb rising behind the dome hill, per prayer (cropped from the phone's paintings). */
@Composable
fun Sky(p: P?, dim: Float = 0.2f, content: @Composable BoxScope.() -> Unit) = Box(Modifier.fillMaxSize().background(SK.bg)) {
    if (p != null) {
        val res = when (p) {
            P.fajr -> R.drawable.sky_fajr
            P.dhuhr -> R.drawable.sky_dhuhr
            P.asr -> R.drawable.sky_asr
            P.maghrib -> R.drawable.sky_maghrib
            P.isha -> R.drawable.sky_isha
        }
        Image(painterResource(res), null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
        Box(Modifier.fillMaxSize().background(SK.bg.copy(alpha = dim)))
        Box(Modifier.fillMaxSize().background(androidx.compose.ui.graphics.Brush.verticalGradient(0f to SK.bg.copy(alpha = 0.35f), 0.55f to SK.bg.copy(alpha = 0.15f), 0.75f to Color.Transparent)))
    }
    content()
}

/** Liquid Glass at watch scale: frosted charcoal-slate tint and a misty sage-teal rim. */
fun Modifier.glass(radius: Dp = 22.dp, lit: Boolean = false): Modifier {
    val shape = RoundedCornerShape(radius)
    val brush = androidx.compose.ui.graphics.Brush.verticalGradient(
        if (lit) listOf(SK.lilac.copy(alpha = 0.34f), SK.plum.copy(alpha = 0.55f)) else listOf(SK.plum.copy(alpha = 0.72f), SK.plum.copy(alpha = 0.38f))
    )
    return this.background(brush, shape).border(1.dp, if (lit) SK.lilac.copy(alpha = 0.65f) else SK.slate.copy(alpha = 0.45f), shape)
}

/** Pill button: candle when primary, glass otherwise. */
@Composable
fun Pill(label: String, primary: Boolean = false, width: Dp = 136.dp, onClick: () -> Unit) = Box(
    Modifier
        .widthIn(min = width)
        .height(44.dp)
        .then(if (primary) Modifier.background(SK.candle, RoundedCornerShape(22.dp)) else Modifier.glass(22.dp))
        .clickable(onClick = onClick)
        .padding(horizontal = 16.dp),
    contentAlignment = Alignment.Center,
) { T(label, 17.sp, color = if (primary) SK.ink else SK.pearl, weight = FontWeight.SemiBold) }
