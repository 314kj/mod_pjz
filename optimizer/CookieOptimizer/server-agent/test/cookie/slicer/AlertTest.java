package cookie.slicer;

import com.sun.net.httpserver.HttpServer;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;

/** The optional Discord alert: address check, message body, one POST that never throws. */
public final class AlertTest {
    static int bad;
    static void check(String name, boolean ok) {
        System.out.println((ok ? "ok    " : "FAIL  ") + name);
        if (!ok) bad++;
    }

    public static void main(String[] a) throws Exception {
        check("A1 Discord address accepted", Alert.accepted("https://discord.com/api/webhooks/1/x"));
        check("A2 other address refused", !Alert.accepted("https://example.com/api/webhooks/1/x")
            && !Alert.accepted("http://discord.com/api/webhooks/1/x") && !Alert.accepted(null));
        check("A3 body escapes quotes, backslash, newline",
            Alert.body("a\"b\\c\nd").equals("{\"content\":\"a\\\"b\\\\c\\nd\"}"));
        check("A4 body is cut at 1500", Alert.body("x".repeat(5000)).length() == 1500 + 14);

        final String[] got = new String[2];
        HttpServer s = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        s.createContext("/", ex -> {
            got[0] = new String(ex.getRequestBody().readAllBytes(), StandardCharsets.UTF_8);
            got[1] = ex.getRequestMethod() + " " + ex.getRequestHeaders().getFirst("Content-Type");
            ex.sendResponseHeaders(204, -1);
            ex.close();
        });
        s.start();
        try {
            Alert.post("http://127.0.0.1:" + s.getAddress().getPort() + "/hook", Alert.body("hello"));
        } finally {
            s.stop(0);
        }
        check("A5 one POST with the JSON body", "{\"content\":\"hello\"}".equals(got[0])
            && "POST application/json".equals(got[1]));
        Alert.post("http://127.0.0.1:1/nobody", "{}"); // refused connection: only a log line
        check("A6 a dead address does not throw", true);
        Config.alertWebhook = "";
        Alert.notWorking("test");
        Config.alertWebhook = "https://example.com/x";
        Alert.notWorking("test");
        check("A7 no address / wrong address: nothing sent, no throw", true);
        System.out.println(bad == 0 ? "AlertTest: all passed" : "AlertTest: " + bad + " FAILED");
        System.exit(bad == 0 ? 0 : 1);
    }
}
