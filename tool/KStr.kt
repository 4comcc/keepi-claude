package com.egyptweb.keepi

import android.content.Context
import java.util.Locale

/** ترجمة نصوص الجانب الأصلي (إشعارات ورسائل Toast) حسب لغة التطبيق المختارة. */
object KStr {
    private val langs = listOf("ar", "en", "fr", "es", "pt", "id", "tr")

    // المفتاح: النص العربي ← [en, fr, es, pt, id, tr]
    private val map = mapOf(
        "الزر العائم يعمل" to listOf("Floating button is on", "Le bouton flottant est actif", "El botón flotante está activo", "O botão flutuante está ativo", "Tombol mengambang aktif", "Kayan düğme açık"),
        "إيقاف" to listOf("Stop", "Arrêter", "Detener", "Parar", "Hentikan", "Durdur"),
        "تم حفظ النص" to listOf("Text saved", "Texte enregistré", "Texto guardado", "Texto salvo", "Teks disimpan", "Metin kaydedildi"),
        "تم حفظ الرابط" to listOf("Link saved", "Lien enregistré", "Enlace guardado", "Link salvo", "Tautan disimpan", "Bağlantı kaydedildi"),
        "تم حفظ رابط الفيديو" to listOf("Video link saved", "Lien vidéo enregistré", "Enlace de vídeo guardado", "Link de vídeo salvo", "Tautan video disimpan", "Video bağlantısı kaydedildi"),
        "تم حفظ الصورة" to listOf("Image saved", "Image enregistrée", "Imagen guardada", "Imagem salva", "Gambar disimpan", "Görsel kaydedildi"),
        "تم حفظ الصور" to listOf("Images saved", "Images enregistrées", "Imágenes guardadas", "Imagens salvas", "Gambar disimpan", "Görseller kaydedildi"),
        "تم حفظ لقطة الشاشة" to listOf("Screenshot saved", "Capture enregistrée", "Captura guardada", "Captura salva", "Tangkapan layar disimpan", "Ekran görüntüsü kaydedildi"),
        "تم حفظ لقطة الشاشة في Keepi" to listOf("Screenshot saved to Keepi", "Capture enregistrée dans Keepi", "Captura guardada en Keepi", "Captura salva no Keepi", "Tangkapan layar disimpan ke Keepi", "Ekran görüntüsü Keepi'ye kaydedildi"),
        "تعذّر حفظ لقطة الشاشة" to listOf("Could not save the screenshot", "Impossible d'enregistrer la capture", "No se pudo guardar la captura", "Não foi possível salvar a captura", "Tidak dapat menyimpan tangkapan layar", "Ekran görüntüsü kaydedilemedi"),
        "يلزم السماح بقراءة الصور لحفظ لقطة الشاشة" to listOf("Photo access is needed to save the screenshot", "L'accès aux photos est requis pour enregistrer la capture", "Se necesita acceso a las fotos para guardar la captura", "É necessário acesso às fotos para salvar a captura", "Perlu akses foto untuk menyimpan tangkapan layar", "Ekran görüntüsünü kaydetmek için fotoğraf erişimi gerekli"),
        "لا توجد لقطات شاشة" to listOf("No screenshots found", "Aucune capture d'écran", "No hay capturas de pantalla", "Nenhuma captura de tela", "Tidak ada tangkapan layar", "Ekran görüntüsü yok"),
        "لا توجد لقطة شاشة حديثة (خلال آخر 24 ساعة)" to listOf("No recent screenshot (last 24 hours)", "Aucune capture récente (dernières 24 h)", "No hay capturas recientes (últimas 24 horas)", "Nenhuma captura recente (últimas 24 horas)", "Tidak ada tangkapan layar terbaru (24 jam terakhir)", "Yakın tarihli ekran görüntüsü yok (son 24 saat)"),
        "هذه اللقطة محفوظة مسبقاً" to listOf("This screenshot is already saved", "Cette capture est déjà enregistrée", "Esta captura ya está guardada", "Esta captura já está salva", "Tangkapan layar ini sudah disimpan", "Bu ekran görüntüsü zaten kayıtlı"),
        "تعذّر الوصول إلى الصور" to listOf("Could not access photos", "Impossible d'accéder aux photos", "No se pudo acceder a las fotos", "Não foi possível acessar as fotos", "Tidak dapat mengakses foto", "Fotoğraflara erişilemedi"),
        "الحافظة فارغة أو ليست نصاً أو صورة" to listOf("Clipboard is empty or not text/image", "Le presse-papiers est vide ou ne contient ni texte ni image", "El portapapeles está vacío o no es texto ni imagen", "A área de transferência está vazia ou não é texto nem imagem", "Papan klip kosong atau bukan teks/gambar", "Pano boş ya da metin/görsel değil"),
        "الحافظة فارغة أو ليست نصاً" to listOf("Clipboard is empty or not text", "Le presse-papiers est vide ou ne contient pas de texte", "El portapapeles está vacío o no es texto", "A área de transferência está vazia ou não é texto", "Papan klip kosong atau bukan teks", "Pano boş ya da metin değil"),
        "تم حفظ الحافظة في Keepi" to listOf("Clipboard saved to Keepi", "Presse-papiers enregistré dans Keepi", "Portapapeles guardado en Keepi", "Área de transferência salva no Keepi", "Papan klip disimpan ke Keepi", "Pano Keepi'ye kaydedildi"),
        "محفوظ مسبقاً في Keepi" to listOf("Already saved in Keepi", "Déjà enregistré dans Keepi", "Ya guardado en Keepi", "Já salvo no Keepi", "Sudah tersimpan di Keepi", "Zaten Keepi'de kayıtlı"),
        "تعذّر الحفظ" to listOf("Could not save", "Enregistrement impossible", "No se pudo guardar", "Não foi possível salvar", "Tidak dapat menyimpan", "Kaydedilemedi"),
        "Keepi: تعذّر التشغيل من هذا الزر، استخدم اختصار الأيقونة" to listOf("Keepi: could not run from this tile, use the icon shortcut", "Keepi : impossible de lancer depuis ce bouton, utilisez le raccourci de l'icône", "Keepi: no se pudo ejecutar desde este botón, usa el acceso directo del icono", "Keepi: não foi possível executar por este botão, use o atalho do ícone", "Keepi: tidak dapat dijalankan dari tombol ini, gunakan pintasan ikon", "Keepi: bu düğmeden çalıştırılamadı, simge kısayolunu kullanın"),
        "لا يوجد نص" to listOf("No text", "Aucun texte", "No hay texto", "Nenhum texto", "Tidak ada teks", "Metin yok"),
        "تم الحفظ في Keepi" to listOf("Saved to Keepi", "Enregistré dans Keepi", "Guardado en Keepi", "Salvo no Keepi", "Disimpan ke Keepi", "Keepi'ye kaydedildi"),
        "لا توجد صورة" to listOf("No image", "Aucune image", "No hay imagen", "Nenhuma imagem", "Tidak ada gambar", "Görsel yok"),
        "تم حفظ الصورة في Keepi" to listOf("Image saved to Keepi", "Image enregistrée dans Keepi", "Imagen guardada en Keepi", "Imagem salva no Keepi", "Gambar disimpan ke Keepi", "Görsel Keepi'ye kaydedildi"),
        "تم حفظ الصور في Keepi" to listOf("Images saved to Keepi", "Images enregistrées dans Keepi", "Imágenes guardadas en Keepi", "Imagens salvas no Keepi", "Gambar disimpan ke Keepi", "Görseller Keepi'ye kaydedildi"),
        "تم حفظ بعض الصور وتعذّر الباقي" to listOf("Some images were saved, others failed", "Certaines images ont été enregistrées, d'autres ont échoué", "Se guardaron algunas imágenes y otras fallaron", "Algumas imagens foram salvas e outras falharam", "Sebagian gambar disimpan, sebagian gagal", "Bazı görseller kaydedildi, bazıları kaydedilemedi"),
        "التقاط الشاشة جاهز: المس النقطة مرتين" to listOf("Screen capture ready: double-tap the bubble", "Capture d'écran prête : touchez la bulle deux fois", "Captura lista: toca la burbuja dos veces", "Captura pronta: toque duas vezes na bolha", "Tangkapan layar siap: ketuk gelembung dua kali", "Ekran görüntüsü hazır: balona iki kez dokunun"),
        "تم إلغاء التقاط الشاشة" to listOf("Screen capture cancelled", "Capture d'écran annulée", "Captura de pantalla cancelada", "Captura de tela cancelada", "Tangkapan layar dibatalkan", "Ekran görüntüsü iptal edildi"),
        "تعذّر حفظ الصورة" to listOf("Could not save the image", "Impossible d'enregistrer l'image", "No se pudo guardar la imagen", "Não foi possível salvar a imagem", "Tidak dapat menyimpan gambar", "Görsel kaydedilemedi"),
    )

    /** لغة التطبيق كما يحفظها Flutter (flutter.lang)، وإلا لغة الجهاز، وإلا الإنجليزية. */
    fun lang(ctx: Context): String {
        val saved = try {
            ctx.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                .getString("flutter.lang", null)
        } catch (_: Exception) { null }
        val c = saved ?: Locale.getDefault().language
        return if (c in langs) c else "en"
    }

    fun t(ctx: Context, ar: String): String {
        val l = lang(ctx)
        if (l == "ar") return ar
        val row = map[ar] ?: return ar
        return row.getOrNull(langs.indexOf(l) - 1) ?: row[0]
    }
}
