package com.codewithmax.usage_collector

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import org.json.JSONObject
import java.security.KeyStore
import java.security.MessageDigest
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec

/**
 * Einstellungen der Limit-Sperre: an/aus, Tageslimits pro App, Sperr-PIN
 * (nur als Hash) und Apps, die heute schon per PIN entsperrt wurden.
 *
 * Liegt als ein verschlüsselter Eintrag (AES-GCM, Schlüssel im
 * Android-Keystore) in den privaten SharedPreferences. So kann der
 * Sperr-Dienst alles lesen, ohne die Datenbank zu öffnen, und es liegt
 * trotzdem nichts im Klartext auf dem Gerät.
 */
class BlockStore(private val context: Context) {

    data class Config(
        val enabled: Boolean,
        /** Paket -> Tageslimit in Minuten */
        val limits: Map<String, Int>,
        /** Paket -> Tag (yyyymmdd), an dem es per PIN entsperrt wurde */
        val unlocked: Map<String, Int>,
        val hasPin: Boolean,
    )

    companion object {
        private const val PREFS = "app_block"
        private const val KEY = "data"
        private const val ALIAS = "tracking_block_key"
        private const val ITERATIONS = 20_000
        private const val MAX_TRIES = 5
        private const val LOCKOUT_MS = 60_000L
        private val lock = Any()
    }

    fun config(): Config {
        val o = read()
        val limits = mutableMapOf<String, Int>()
        o.optJSONObject("limits")?.let { l -> l.keys().forEach { limits[it] = l.optInt(it) } }
        val unlocked = mutableMapOf<String, Int>()
        o.optJSONObject("unlocked")?.let { u -> u.keys().forEach { unlocked[it] = u.optInt(it) } }
        return Config(o.optBoolean("enabled"), limits, unlocked, o.has("pinHash"))
    }

    fun setConfig(enabled: Boolean, limits: Map<String, Int>) = update { o ->
        o.put("enabled", enabled)
        val l = JSONObject()
        for ((pkg, minutes) in limits) l.put(pkg, minutes)
        o.put("limits", l)
    }

    /** Neue Sperr-PIN (4–8 Ziffern) als gesalzener PBKDF2-Hash. */
    fun setPin(pin: String) = update { o ->
        val salt = ByteArray(16).also { SecureRandom().nextBytes(it) }
        o.put("pinSalt", b64(salt))
        o.put("pinHash", b64(hash(pin, salt)))
        o.put("failed", 0)
        o.put("lockUntil", 0L)
    }

    /**
     * PIN prüfen. Nach 5 falschen Versuchen 60 s Pause.
     * Ergebnis: (richtig?, Sekunden Wartezeit)
     */
    fun verifyPin(pin: String): Pair<Boolean, Int> = synchronized(lock) {
        val o = read()
        val now = System.currentTimeMillis()
        val until = o.optLong("lockUntil")
        if (until > now) return Pair(false, ((until - now + 999) / 1000).toInt())
        val salt = o.optString("pinSalt", "")
        val expected = o.optString("pinHash", "")
        if (salt.isEmpty() || expected.isEmpty()) return Pair(false, 0)
        val ok = MessageDigest.isEqual(hash(pin, unb64(salt)), unb64(expected))
        var wait = 0
        if (ok) {
            o.put("failed", 0)
        } else {
            val failed = o.optInt("failed") + 1
            if (failed >= MAX_TRIES) {
                o.put("failed", 0)
                o.put("lockUntil", now + LOCKOUT_MS)
                wait = (LOCKOUT_MS / 1000).toInt()
            } else {
                o.put("failed", failed)
            }
        }
        write(o)
        Pair(ok, wait)
    }

    /** App bis Mitternacht freigeben (nach PIN und doppelter Bestätigung). */
    fun unlockToday(pkg: String, dayKey: Int) = update { o ->
        val u = o.optJSONObject("unlocked") ?: JSONObject()
        // Alte Tage aufräumen
        for (k in u.keys().asSequence().toList()) if (u.optInt(k) != dayKey) u.remove(k)
        u.put(pkg, dayKey)
        o.put("unlocked", u)
    }

    // ---------- Speicher ----------

    private fun read(): JSONObject = synchronized(lock) {
        val stored = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY, null)
            ?: return JSONObject()
        try {
            JSONObject(String(decrypt(stored)))
        } catch (e: Exception) {
            JSONObject() // beschädigt: Sperre aus statt Absturz
        }
    }

    private fun write(o: JSONObject) {
        synchronized(lock) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putString(KEY, encrypt(o.toString().toByteArray()))
                .commit()
        }
    }

    private fun update(block: (JSONObject) -> Unit) {
        synchronized(lock) {
            val o = read()
            block(o)
            write(o)
        }
    }

    private fun hash(pin: String, salt: ByteArray): ByteArray {
        val spec = PBEKeySpec(pin.toCharArray(), salt, ITERATIONS, 256)
        return SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded
    }

    private fun b64(b: ByteArray) = Base64.encodeToString(b, Base64.NO_WRAP)
    private fun unb64(s: String) = Base64.decode(s, Base64.NO_WRAP)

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
        return b64(c.iv + c.doFinal(plain))
    }

    private fun decrypt(text: String): ByteArray {
        val data = unb64(text)
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128, data, 0, 12))
        return c.doFinal(data, 12, data.size - 12)
    }
}
