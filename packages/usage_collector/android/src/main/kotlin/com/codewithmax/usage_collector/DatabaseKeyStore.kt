package com.codewithmax.usage_collector

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import java.security.KeyStore
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/**
 * Liefert den Schlüssel für die verschlüsselte Datenbank.
 *
 * Der eigentliche Datenbank-Schlüssel (32 Zufallsbytes) liegt nur
 * verschlüsselt in den SharedPreferences. Verschlüsselt wird er mit einem
 * AES-Schlüssel im Android-Keystore: Der verlässt nie die sichere Hardware
 * (TEE/StrongBox) und kann nicht ausgelesen werden, auch nicht mit Root.
 *
 * Bewusst ohne "Nutzer muss authentifiziert sein": Der stündliche
 * Hintergrund-Job muss die Datenbank auch bei gesperrtem Handy öffnen können.
 */
class DatabaseKeyStore(private val context: Context) {

    private companion object {
        const val KEYSTORE = "AndroidKeyStore"
        const val ALIAS = "tracking_db_wrap_key"
        const val PREFS = "secure_db"
        const val PREF_KEY = "wrapped_db_key"
        const val GCM_TAG_BITS = 128
    }

    /** Datenbank-Schlüssel als Hex-String (64 Zeichen). */
    @Synchronized
    fun databaseKey(): String {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val stored = prefs.getString(PREF_KEY, null)
        val raw = if (stored != null) {
            unwrap(stored)
        } else {
            val fresh = ByteArray(32).also { SecureRandom().nextBytes(it) }
            // commit() statt apply(): Der Schlüssel muss sicher gespeichert
            // sein, bevor die Datenbank damit verschlüsselt wird
            check(prefs.edit().putString(PREF_KEY, wrap(fresh)).commit()) {
                "Datenbank-Schlüssel konnte nicht gespeichert werden"
            }
            fresh
        }
        return raw.joinToString("") { "%02x".format(it) }
    }

    private fun wrappingKey(): SecretKey {
        val ks = KeyStore.getInstance(KEYSTORE).apply { load(null) }
        (ks.getKey(ALIAS, null) as? SecretKey)?.let { return it }
        val gen = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, KEYSTORE)
        gen.init(
            KeyGenParameterSpec.Builder(
                ALIAS,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
            )
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .build()
        )
        return gen.generateKey()
    }

    private fun wrap(plain: ByteArray): String {
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, wrappingKey())
        val iv = cipher.iv
        val enc = cipher.doFinal(plain)
        return Base64.encodeToString(iv + enc, Base64.NO_WRAP)
    }

    private fun unwrap(stored: String): ByteArray {
        val data = Base64.decode(stored, Base64.NO_WRAP)
        val iv = data.copyOfRange(0, 12)
        val enc = data.copyOfRange(12, data.size)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, wrappingKey(), GCMParameterSpec(GCM_TAG_BITS, iv))
        return cipher.doFinal(enc)
    }
}
