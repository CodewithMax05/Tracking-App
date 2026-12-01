package com.codewithmax.usage_collector

import android.app.Notification
import android.content.ComponentName
import android.media.session.MediaController
import android.media.session.MediaSession
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

/**
 * Erkennt, wann eine App Medien abspielt (Musik, Podcasts, Videos), und
 * zählt Benachrichtigungen pro App (wie Digital Wellbeing).
 *
 * Läuft nur, wenn der Nutzer unter "Benachrichtigungszugriff" zustimmt.
 * Gespeichert wird nur: App, Art des Ereignisses, Zeitpunkt. Titel, Text
 * oder Absender einer Benachrichtigung werden nie gelesen.
 */
class MediaListenerService : NotificationListenerService() {

    private var sessionManager: MediaSessionManager? = null
    private val callbacks = HashMap<MediaSession.Token, Pair<MediaController, MediaController.Callback>>()

    /** Sitzungen, die gerade spielen (Token -> Paket). */
    private val playing = HashMap<MediaSession.Token, String>()

    /** Letzter Zeitstempel je Benachrichtigung, um Aktualisierungen nicht doppelt zu zählen. */
    private val lastWhen = HashMap<String, Long>()

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val n = sbn.notification ?: return
        // Dauerhafte (Musik, Navi, Downloads) und Gruppen-Zusammenfassungen zählen nicht
        if (sbn.isOngoing || (n.flags and Notification.FLAG_GROUP_SUMMARY) != 0) return
        if (sbn.packageName == packageName) return
        // Messenger aktualisieren eine Benachrichtigung pro Chat: neue
        // Nachricht = neuer Zeitstempel, reine Aktualisierung = gleicher
        val stamp = if (n.`when` > 0) n.`when` else sbn.postTime
        if (lastWhen[sbn.key] == stamp) return
        if (lastWhen.size > 1000) lastWhen.clear()
        lastWhen[sbn.key] = stamp
        record(sbn.packageName, MediaLog.TYPE_NOTIFICATION)
    }

    private val sessionsListener = MediaSessionManager.OnActiveSessionsChangedListener { list ->
        update(list ?: emptyList())
    }

    override fun onListenerConnected() {
        val msm = getSystemService(MediaSessionManager::class.java) ?: return
        sessionManager = msm
        val me = ComponentName(this, MediaListenerService::class.java)
        try {
            msm.addOnActiveSessionsChangedListener(sessionsListener, me)
            update(msm.getActiveSessions(me))
        } catch (e: SecurityException) {
            // Zugriff wurde zwischendurch entzogen
        }
    }

    override fun onListenerDisconnected() {
        sessionManager?.removeOnActiveSessionsChangedListener(sessionsListener)
        for (token in callbacks.keys.toList()) stopTracking(token)
    }

    private fun update(controllers: List<MediaController>) {
        val tokens = controllers.map { it.sessionToken }.toSet()
        // Verschwundene Sitzungen beenden
        for (token in callbacks.keys.filter { it !in tokens }) stopTracking(token)
        // Neue Sitzungen beobachten
        for (c in controllers) {
            if (callbacks.containsKey(c.sessionToken)) continue
            val cb = object : MediaController.Callback() {
                override fun onPlaybackStateChanged(state: PlaybackState?) = onState(c, state)
                override fun onSessionDestroyed() = stopTracking(c.sessionToken)
            }
            c.registerCallback(cb)
            callbacks[c.sessionToken] = c to cb
            onState(c, c.playbackState)
        }
    }

    private fun onState(c: MediaController, state: PlaybackState?) {
        val isPlaying = state?.state == PlaybackState.STATE_PLAYING ||
            state?.state == PlaybackState.STATE_BUFFERING
        val token = c.sessionToken
        val pkg = c.packageName
        val was = playing.containsKey(token)
        if (isPlaying && !was) {
            playing[token] = pkg
            // Nur der Übergang zählt: erste spielende Sitzung dieser App
            if (playing.values.count { it == pkg } == 1) record(pkg, MediaLog.TYPE_PLAYING)
        } else if (!isPlaying && was) {
            playing.remove(token)
            if (playing.values.none { it == pkg }) record(pkg, MediaLog.TYPE_STOPPED)
        }
    }

    private fun stopTracking(token: MediaSession.Token) {
        callbacks.remove(token)?.let { (c, cb) ->
            c.unregisterCallback(cb)
            onState(c, null)
        }
    }

    private fun record(pkg: String, type: Int) {
        try {
            MediaLog.append(applicationContext, pkg, type, System.currentTimeMillis())
        } catch (e: Exception) {
            // Lieber ein Event verlieren als den Dienst abstürzen lassen
        }
    }
}
