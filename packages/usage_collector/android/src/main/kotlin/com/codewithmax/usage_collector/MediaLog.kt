package com.codewithmax.usage_collector

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import java.io.File
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/**
 * Zwischenspeicher für Medien- und Benachrichtigungs-Events, bis die App
 * (oder der Hintergrund-Job) sie in die verschlüsselte Datenbank übernimmt.
 *
 * Jede Zeile ist einzeln mit AES-GCM verschlüsselt (Schlüssel im
 * Android-Keystore), damit auch dieser Puffer nie Klartext enthält.
 */
object MediaLog {
    const val TYPE_PLAYING = 1001
    const val TYPE_STOPPED = 1002
    const val TYPE_NOTIFICATION = 1003

    private const val FILE = "media_events.log"
    private const val ALIAS = "tracking_media_log_key"
    private val lock = Any()

    fun append(context: Context, pkg: String, type: Int, time: Long) {
        val line = encrypt("$pkg\t$type\t$time".toByteArray())
        synchronized(lock) {
            File(context.filesDir, FILE).appendText(line + "\n")
        }
    }

    /** Alle gespeicherten Events lesen und den Puffer leeren. */
    fun drain(context: Context): List<Map<String, Any?>> {
        val lines = synchronized(lock) {
            val f = File(context.filesDir, FILE)
            if (!f.exists()) return emptyList()
            val l = f.readLines()
            f.delete()
            l
        }
        return lines.filter { it.isNotBlank() }.mapNotNull { line ->
            try {
                val (pkg, type, time) = String(decrypt(line)).split('\t')
                mapOf(
                    "package" to pkg,
                    "className" to null,
                    "type" to type.toInt(),
                    "timestamp" to time.toLong(),
                )
            } catch (e: Exception) {
                null // beschädigte Zeile überspringen
            }
        }
    }

    private fun key(): SecretKey {
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (ks.getKey(ALIAS, null) as? SecretKey)?.let { return it }
        val gen = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        gen.init(
            KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .build()
        )
        return gen.generateKey()
    }

    private fun encrypt(plain: ByteArray): String {
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.ENCRYPT_MODE, key())
        return Base64.encodeToString(c.iv + c.doFinal(plain), Base64.NO_WRAP)
    }

    private fun decrypt(line: String): ByteArray {
        val data = Base64.decode(line, Base64.NO_WRAP)
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128, data, 0, 12))
        return c.doFinal(data, 12, data.size - 12)
    }
}
