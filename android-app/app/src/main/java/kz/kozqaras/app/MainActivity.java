package kz.kozqaras.app;

import android.Manifest;
import android.app.Activity;
import android.app.AlertDialog;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.text.InputType;
import android.view.View;
import android.view.WindowManager;
import android.webkit.GeolocationPermissions;
import android.webkit.JavascriptInterface;
import android.webkit.PermissionRequest;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * Közqaras — Android қосымшасы.
 * Веб-қосымша (backend/web) APK ішінде тұрады және https://appassets.androidplatform.net/ мекенжайынан
 * ашылады (камера мен микрофон үшін қауіпсіз мекенжай керек). Тек /api/... сұраныстары
 * баптаулардағы серверге жіберіледі: компьютердегі http://192.168.x.x:8000, cloudflared немесе Render.
 */
public class MainActivity extends Activity {

    private static final String HOST = "appassets.androidplatform.net";
    private static final String START = "https://" + HOST + "/app/index.html";
    private static final String PREFS = "kozqaras";
    private static final int REQ_PERMS = 10;
    private static final int REQ_FILE = 11;

    private WebView web;
    private SharedPreferences prefs;
    private PermissionRequest pendingWebPermission;
    private GeolocationPermissions.Callback pendingGeo;
    private String pendingGeoOrigin;
    private ValueCallback<Uri[]> fileCallback;
    private AlertDialog serverDialog;
    private long lastDownDialog = 0;
    private final Handler ui = new Handler(Looper.getMainLooper());

    // Fetch '/api/...' → сервер мекенжайы. Сервер жауап бермесе — баптау терезесі ашылады.
    private static final String SHIM = "<script>(function(){"
            + "var N=window.KozqarasNative;var f=window.fetch;"
            + "window.fetch=function(u,o){var api=typeof u==='string'&&u.indexOf('/api/')===0;"
            + "if(api&&N)u=N.server()+u;var p=f.call(this,u,o);"
            + "if(api&&N)p=p.catch(function(e){N.serverDown();throw e;});return p;};"
            + "window.kozqarasServer=function(){N&&N.openServerSettings();};"
            // Service worker APK ішінде керек емес (файлдар телефонда тұр)
            + "if(navigator.serviceWorker){try{navigator.serviceWorker.register=function(){return Promise.reject(new Error('sw off'));};}catch(e){}}"
            + "})();</script>";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        prefs = getSharedPreferences(PREFS, MODE_PRIVATE);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);

        web = new WebView(this);
        web.setBackgroundColor(Color.WHITE);
        setContentView(web);

        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setDatabaseEnabled(true);
        s.setMediaPlaybackRequiresUserGesture(false);
        s.setGeolocationEnabled(true);
        s.setAllowFileAccess(false);
        s.setMixedContentMode(WebSettings.MIXED_CONTENT_ALWAYS_ALLOW);
        s.setTextZoom(100);

        web.addJavascriptInterface(new Bridge(), "KozqarasNative");
        web.setWebViewClient(new Client());
        web.setWebChromeClient(new Chrome());

        askBasicPermissions();
        if (savedInstanceState != null) {
            web.restoreState(savedInstanceState);
        } else {
            web.loadUrl(START);
        }
        if (server().isEmpty()) {
            ui.postDelayed(() -> showServerDialog(null), 600);
        } else {
            checkServer(false);
        }
    }

    @Override
    protected void onSaveInstanceState(Bundle out) {
        super.onSaveInstanceState(out);
        web.saveState(out);
    }

    @Override
    public void onBackPressed() {
        if (web.canGoBack()) web.goBack();
        else super.onBackPressed();
    }

    // ---------------- Сервер мекенжайы ----------------

    private String server() {
        String v = prefs.getString("server", "");
        return v == null ? "" : v;
    }

    private static String normalize(String v) {
        v = v.trim();
        while (v.endsWith("/")) v = v.substring(0, v.length() - 1);
        if (v.isEmpty()) return v;
        if (!v.startsWith("http://") && !v.startsWith("https://")) {
            // IP немесе localhost → http және :8000, әйтпесе (домен) → https
            boolean ip = v.matches("^[0-9.]+(:\\d+)?$") || v.startsWith("localhost");
            v = (ip ? "http://" : "https://") + v;
            if (ip && !v.matches(".*:\\d+$")) v = v + ":8000";
        }
        return v;
    }

    /** null — бәрі дұрыс, әйтпесе қате себебі. Фондық ағында шақырылады. */
    private static String health(String base) {
        if (base.isEmpty()) return "мекенжай жазылмаған";
        HttpURLConnection c = null;
        try {
            c = (HttpURLConnection) new URL(base + "/api/health").openConnection();
            c.setConnectTimeout(7000);
            c.setReadTimeout(15000);
            int code = c.getResponseCode();
            if (code != 200) return "HTTP " + code;
            InputStream in = c.getInputStream();
            String body = new String(readAll(in), StandardCharsets.UTF_8);
            if (body.contains("\"ai\":false") || body.contains("\"ai\": false")) return "AI өшірулі: .env ішіндегі GEMINI кілттерін тексеріңіз";
            return null;
        } catch (Exception e) {
            String m = e.getClass().getSimpleName();
            return m + (e.getMessage() != null ? ": " + e.getMessage() : "");
        } finally {
            if (c != null) c.disconnect();
        }
    }

    private void checkServer(boolean toastOk) {
        final String base = server();
        new Thread(() -> {
            String err = health(base);
            ui.post(() -> {
                if (isFinishing()) return;
                if (err == null) {
                    if (toastOk) Toast.makeText(this, "Байланыс бар ✅", Toast.LENGTH_SHORT).show();
                } else {
                    showServerDialog("Серверге қосылу мүмкін болмады ❌\n" + err);
                }
            });
        }).start();
    }

    private void showServerDialog(String message) {
        if (serverDialog != null && serverDialog.isShowing()) return;
        int pad = (int) (20 * getResources().getDisplayMetrics().density);

        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(pad, pad / 2, pad, 0);

        TextView info = new TextView(this);
        info.setTextSize(16);
        info.setText((message != null ? message + "\n\n" : "")
                + "Сервер мекенжайын жазыңыз:\n"
                + "• Компьютер (бір Wi-Fi): 192.168.x.x:8000\n"
                + "• cloudflared немесе Render: https://...");
        box.addView(info);

        final EditText input = new EditText(this);
        input.setTextSize(18);
        input.setSingleLine(true);
        input.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_URI);
        input.setHint("http://192.168.1.10:8000");
        input.setText(server());
        input.setContentDescription("Сервер мекенжайы");
        box.addView(input);

        final TextView status = new TextView(this);
        status.setTextSize(16);
        status.setPadding(0, pad / 2, 0, 0);
        box.addView(status);

        serverDialog = new AlertDialog.Builder(this)
                .setTitle("🌐 Közqaras сервері")
                .setView(box)
                .setPositiveButton("Сақтау", null)
                .setNeutralButton("Тексеру", null)
                .setNegativeButton("Жабу", null)
                .create();
        serverDialog.setOnShowListener(d -> {
            serverDialog.getButton(AlertDialog.BUTTON_NEUTRAL).setOnClickListener(v -> {
                final String base = normalize(input.getText().toString());
                status.setText("Тексеріп жатырмын…");
                new Thread(() -> {
                    String err = health(base);
                    ui.post(() -> status.setText(err == null ? "Байланыс бар ✅" : "Байланыс жоқ ❌ " + err));
                }).start();
            });
            serverDialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(v -> {
                String base = normalize(input.getText().toString());
                prefs.edit().putString("server", base).apply();
                serverDialog.dismiss();
                web.reload();
                checkServer(true);
            });
        });
        serverDialog.show();
    }

    private class Bridge {
        @JavascriptInterface
        public String server() {
            return MainActivity.this.server();
        }

        @JavascriptInterface
        public void openServerSettings() {
            ui.post(() -> showServerDialog(null));
        }

        @JavascriptInterface
        public void serverDown() {
            ui.post(() -> {
                long now = System.currentTimeMillis();
                if (now - lastDownDialog < 30000) return;
                lastDownDialog = now;
                showServerDialog("Серверге қосылу мүмкін болмады ❌");
            });
        }
    }

    // ---------------- Веб-қосымша файлдары (APK ішінен) ----------------

    private class Client extends WebViewClient {
        @Override
        public WebResourceResponse shouldInterceptRequest(WebView view, WebResourceRequest req) {
            Uri u = req.getUrl();
            if (!HOST.equals(u.getHost())) return null;
            String path = u.getPath() == null ? "/" : u.getPath();
            if (path.endsWith("/")) path += "index.html";
            try {
                byte[] data = readAll(getAssets().open("web" + path));
                String mime = mime(path);
                if (mime.equals("text/html")) {
                    String html = new String(data, StandardCharsets.UTF_8);
                    int i = html.indexOf("<head>");
                    html = i >= 0 ? html.substring(0, i + 6) + SHIM + html.substring(i + 6) : SHIM + html;
                    data = html.getBytes(StandardCharsets.UTF_8);
                }
                WebResourceResponse r = new WebResourceResponse(mime, mime.startsWith("text") || mime.contains("json") ? "utf-8" : null, new ByteArrayInputStream(data));
                Map<String, String> h = new HashMap<>();
                h.put("Cache-Control", "no-cache");
                r.setResponseHeaders(h);
                return r;
            } catch (Exception e) {
                return new WebResourceResponse("text/plain", "utf-8", 404, "Not Found", null, new ByteArrayInputStream(new byte[0]));
            }
        }

        @Override
        public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest req) {
            Uri u = req.getUrl();
            String scheme = u.getScheme() == null ? "" : u.getScheme();
            if (HOST.equals(u.getHost())) return false;
            if (scheme.equals("http") || scheme.equals("https") || scheme.equals("sms") || scheme.equals("tel")
                    || scheme.equals("mailto") || scheme.equals("geo") || scheme.equals("whatsapp") || scheme.equals("intent")) {
                try {
                    Intent i = scheme.equals("intent") ? Intent.parseUri(u.toString(), Intent.URI_INTENT_SCHEME) : new Intent(Intent.ACTION_VIEW, u);
                    startActivity(i);
                } catch (ActivityNotFoundException e) {
                    Toast.makeText(MainActivity.this, "Ашатын қосымша табылмады", Toast.LENGTH_SHORT).show();
                } catch (Exception ignored) {
                }
                return true;
            }
            return false;
        }
    }

    private static String mime(String p) {
        String l = p.toLowerCase();
        if (l.endsWith(".html")) return "text/html";
        if (l.endsWith(".js")) return "application/javascript";
        if (l.endsWith(".css")) return "text/css";
        if (l.endsWith(".png")) return "image/png";
        if (l.endsWith(".webp")) return "image/webp";
        if (l.endsWith(".jpg") || l.endsWith(".jpeg")) return "image/jpeg";
        if (l.endsWith(".svg")) return "image/svg+xml";
        if (l.endsWith(".json") || l.endsWith(".webmanifest")) return "application/json";
        if (l.endsWith(".mp3")) return "audio/mpeg";
        return "application/octet-stream";
    }

    private static byte[] readAll(InputStream in) throws java.io.IOException {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        byte[] buf = new byte[16384];
        int n;
        while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
        in.close();
        return out.toByteArray();
    }

    // ---------------- Камера, микрофон, орын, файл ----------------

    private class Chrome extends WebChromeClient {
        @Override
        public void onPermissionRequest(final PermissionRequest request) {
            ui.post(() -> {
                List<String> need = new ArrayList<>();
                for (String r : request.getResources()) {
                    if (PermissionRequest.RESOURCE_VIDEO_CAPTURE.equals(r) && !has(Manifest.permission.CAMERA))
                        need.add(Manifest.permission.CAMERA);
                    if (PermissionRequest.RESOURCE_AUDIO_CAPTURE.equals(r) && !has(Manifest.permission.RECORD_AUDIO))
                        need.add(Manifest.permission.RECORD_AUDIO);
                }
                if (need.isEmpty()) {
                    request.grant(request.getResources());
                } else {
                    pendingWebPermission = request;
                    requestPermissions(need.toArray(new String[0]), REQ_PERMS);
                }
            });
        }

        @Override
        public void onGeolocationPermissionsShowPrompt(String origin, GeolocationPermissions.Callback callback) {
            if (has(Manifest.permission.ACCESS_FINE_LOCATION)) {
                callback.invoke(origin, true, false);
            } else {
                pendingGeo = callback;
                pendingGeoOrigin = origin;
                requestPermissions(new String[]{Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION}, REQ_PERMS);
            }
        }

        @Override
        public boolean onShowFileChooser(WebView view, ValueCallback<Uri[]> callback, FileChooserParams params) {
            if (fileCallback != null) fileCallback.onReceiveValue(null);
            fileCallback = callback;
            try {
                Intent pick = new Intent(Intent.ACTION_GET_CONTENT);
                pick.addCategory(Intent.CATEGORY_OPENABLE);
                pick.setType("image/*");
                startActivityForResult(Intent.createChooser(pick, "Сурет"), REQ_FILE);
            } catch (Exception e) {
                fileCallback = null;
                return false;
            }
            return true;
        }
    }

    private boolean has(String p) {
        return checkSelfPermission(p) == PackageManager.PERMISSION_GRANTED;
    }

    private void askBasicPermissions() {
        List<String> need = new ArrayList<>();
        for (String p : new String[]{Manifest.permission.CAMERA, Manifest.permission.RECORD_AUDIO, Manifest.permission.ACCESS_FINE_LOCATION}) {
            if (!has(p)) need.add(p);
        }
        if (!need.isEmpty()) requestPermissions(need.toArray(new String[0]), REQ_PERMS);
    }

    @Override
    public void onRequestPermissionsResult(int requestCode, String[] permissions, int[] results) {
        super.onRequestPermissionsResult(requestCode, permissions, results);
        if (pendingWebPermission != null) {
            List<String> ok = new ArrayList<>();
            for (String r : pendingWebPermission.getResources()) {
                if (PermissionRequest.RESOURCE_VIDEO_CAPTURE.equals(r) && has(Manifest.permission.CAMERA)) ok.add(r);
                if (PermissionRequest.RESOURCE_AUDIO_CAPTURE.equals(r) && has(Manifest.permission.RECORD_AUDIO)) ok.add(r);
            }
            if (ok.isEmpty()) pendingWebPermission.deny();
            else pendingWebPermission.grant(ok.toArray(new String[0]));
            pendingWebPermission = null;
        }
        if (pendingGeo != null) {
            pendingGeo.invoke(pendingGeoOrigin, has(Manifest.permission.ACCESS_FINE_LOCATION) || has(Manifest.permission.ACCESS_COARSE_LOCATION), false);
            pendingGeo = null;
        }
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (requestCode == REQ_FILE && fileCallback != null) {
            Uri[] result = null;
            if (resultCode == RESULT_OK && data != null && data.getData() != null) result = new Uri[]{data.getData()};
            fileCallback.onReceiveValue(result);
            fileCallback = null;
        }
    }
}
