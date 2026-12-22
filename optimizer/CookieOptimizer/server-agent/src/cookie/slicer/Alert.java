package cookie.slicer;

import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URI;
import java.nio.charset.StandardCharsets;

/**
 * Optional: one short message to a Discord webhook when the agent cannot work
 * (alert_webhook in CookieSlicer.properties; empty = nothing is sent). Sent from its own
 * daemon thread with short timeouts, so the server never waits for it; a failure only
 * leaves a line in the log. The address is never written to the log.
 */
final class Alert {
    private static String lastSent = "";

    /** Only Discord webhook addresses are accepted. */
    static boolean accepted(String url) {
        return url != null && (url.startsWith("https://discord.com/api/webhooks/")
            || url.startsWith("https://discordapp.com/api/webhooks/"));
    }

    /** The JSON body Discord expects: {"content":"..."} */
    static String body(String text) {
        StringBuilder b = new StringBuilder("{\"content\":\"");
        for (int i = 0; i < text.length() && i < 1500; i++) {
            char c = text.charAt(i);
            if (c == '"' || c == '\\') b.append('\\').append(c);
            else if (c == '\n') b.append("\\n");
            else if (c < 0x20) b.append(' ');
            else b.append(c);
        }
        return b.append("\"}").toString();
    }

    /** Tells the webhook once per reason (the same reason again is not repeated). */
    static synchronized void notWorking(String reason) {
        try {
            String url = Config.alertWebhook;
            if (url == null || url.isEmpty()) return;
            if (!accepted(url)) {
                Log.line("alert_webhook is not a Discord webhook address: no alert is sent");
                return;
            }
            if (reason.equals(lastSent)) return;
            lastSent = reason;
            String text = "Cookie Slicer v" + Agent.VERSION + " is NOT WORKING: " + reason
                + ". The server runs the game's own way (slower map loading).";
            Thread t = new Thread(() -> post(url, body(text)), "CookieSlicer-alert");
            t.setDaemon(true);
            t.start();
        } catch (Throwable ignored) {
            // an alert must never disturb the server
        }
    }

    static void post(String url, String json) {
        try {
            HttpURLConnection c = (HttpURLConnection) URI.create(url).toURL().openConnection();
            c.setConnectTimeout(10_000);
            c.setReadTimeout(10_000);
            c.setRequestMethod("POST");
            c.setDoOutput(true);
            c.setRequestProperty("Content-Type", "application/json");
            try (OutputStream o = c.getOutputStream()) {
                o.write(json.getBytes(StandardCharsets.UTF_8));
            }
            int code = c.getResponseCode();
            Log.line("alert sent to Discord (answer " + code + ")");
            c.disconnect();
        } catch (Throwable t) {
            Log.line("alert to Discord failed: " + t.getClass().getSimpleName());
        }
    }

    private Alert() {}
}
