package za.co.stellenboschfc.security;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.ContentValues;
import android.content.Intent;
import android.graphics.Bitmap;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Environment;
import android.provider.MediaStore;
import android.util.Base64;
import android.view.View;
import android.view.ViewGroup;
import android.webkit.JavascriptInterface;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Toast;

import java.io.File;
import java.io.FileOutputStream;
import java.io.OutputStream;

/**
 * SFC Security Dashboard as an Android app.
 * The app shows the live dashboard (https://stellenboschfc-security.github.io/SFC-Dashboard/) in a full-screen
 * window without browser bars. Every change on the website is visible in the app straight away; the app itself
 * only needs a new version if this wrapper changes. Offline use works through the website's own service worker.
 */
public class MainActivity extends Activity {
    static final String HOME = "https://stellenboschfc-security.github.io/SFC-Dashboard/";
    static final String HOST = "stellenboschfc-security.github.io";
    static final int PICK_FILE = 42;

    WebView web;
    ValueCallback<Uri[]> fileCallback;

    // Makes the dashboard's "Export" / CSV buttons work: they create a file in the page (blob) and click a
    // download link. A WebView cannot save such a file by itself, so the file is handed to the app here.
    static final String SHIM = "(function(){if(window.__sfcApp)return;window.__sfcApp=1;var m=new Map(),o=URL.createObjectURL;"
        + "URL.createObjectURL=function(b){var u=o.call(URL,b);try{if(b instanceof Blob)m.set(u,b)}catch(e){}return u};"
        + "var c=HTMLAnchorElement.prototype.click;HTMLAnchorElement.prototype.click=function(){var h=this.href||'';"
        + "if(this.hasAttribute('download')&&h.indexOf('blob:')===0&&m.has(h)){var b=m.get(h),n=this.getAttribute('download')||'download',r=new FileReader();"
        + "r.onload=function(){var s=String(r.result);SFCAppBridge.save(n,b.type||'application/octet-stream',s.slice(s.indexOf(',')+1))};r.readAsDataURL(b);return}"
        + "return c.call(this)}})();";

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        web = new WebView(this);
        web.setBackgroundColor(0xFFF5F1EA);
        web.setLayoutParams(new ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        setContentView(web);

        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setDatabaseEnabled(true);
        s.setAllowFileAccess(false);
        s.setAllowContentAccess(false);
        s.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
        s.setMediaPlaybackRequiresUserGesture(true);
        s.setSupportZoom(false);
        s.setUserAgentString(s.getUserAgentString() + " SFCApp/1.0 (Android)");

        web.addJavascriptInterface(new Bridge(), "SFCAppBridge");

        web.setWebViewClient(new WebViewClient() {
            @Override
            public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest req) {
                Uri u = req.getUrl();
                if (isDashboard(u)) return false;
                openOutside(u);
                return true;
            }

            @Override
            public void onPageStarted(WebView v, String url, Bitmap icon) {
                v.evaluateJavascript(SHIM, null);
            }

            @Override
            public void onPageFinished(WebView v, String url) {
                v.evaluateJavascript(SHIM, null);
            }

            @Override
            public void onReceivedError(WebView v, WebResourceRequest req, WebResourceError err) {
                if (req.isForMainFrame()) showOffline();
            }
        });

        web.setWebChromeClient(new WebChromeClient() {
            @Override
            public boolean onShowFileChooser(WebView v, ValueCallback<Uri[]> cb, FileChooserParams p) {
                if (fileCallback != null) fileCallback.onReceiveValue(null);
                fileCallback = cb;
                Intent i = new Intent(Intent.ACTION_GET_CONTENT);
                i.addCategory(Intent.CATEGORY_OPENABLE);
                i.setType("*/*");
                try {
                    startActivityForResult(Intent.createChooser(i, "Choose a file"), PICK_FILE);
                } catch (ActivityNotFoundException e) {
                    fileCallback = null;
                    return false;
                }
                return true;
            }
        });

        if (state != null) web.restoreState(state);
        else web.loadUrl(startUrl(getIntent()));
    }

    static boolean isDashboard(Uri u) {
        return u != null && "https".equals(u.getScheme()) && HOST.equals(u.getHost())
            && u.getPath() != null && u.getPath().startsWith("/SFC-Dashboard");
    }

    String startUrl(Intent i) {
        Uri u = i != null ? i.getData() : null;
        return isDashboard(u) ? u.toString() : HOME;
    }

    void openOutside(Uri u) {
        try { startActivity(new Intent(Intent.ACTION_VIEW, u)); } catch (Exception e) { /* nothing can open it */ }
    }

    void showOffline() {
        String html = "<!DOCTYPE html><html><head><meta name='viewport' content='width=device-width,initial-scale=1'>"
            + "<style>body{margin:0;height:100vh;display:flex;align-items:center;justify-content:center;background:#6e0c2c;color:#fff;"
            + "font-family:sans-serif;text-align:center}div{padding:24px}h1{font-size:22px;letter-spacing:.5px}"
            + "a{display:inline-block;margin-top:14px;background:#c9a13b;color:#2b0a14;padding:12px 22px;border-radius:10px;text-decoration:none;font-weight:bold}</style></head>"
            + "<body><div><h1>SFC SECURITY DASHBOARD</h1><p>No internet connection.<br>Open the app once with internet; after that it also works offline.</p>"
            + "<a href='" + HOME + "'>Try again</a></div></body></html>";
        web.loadDataWithBaseURL(null, html, "text/html", "utf-8", null);
    }

    @Override
    protected void onNewIntent(Intent i) {
        super.onNewIntent(i);
        if (i != null && isDashboard(i.getData())) web.loadUrl(i.getData().toString());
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

    @Override
    protected void onActivityResult(int req, int res, Intent data) {
        if (req == PICK_FILE) {
            if (fileCallback != null) {
                Uri[] r = null;
                if (res == RESULT_OK && data != null && data.getData() != null) r = new Uri[]{data.getData()};
                fileCallback.onReceiveValue(r);
                fileCallback = null;
            }
            return;
        }
        super.onActivityResult(req, res, data);
    }

    class Bridge {
        @JavascriptInterface
        public void save(String name, String mime, String b64) {
            final String safe = name.replaceAll("[^A-Za-z0-9._@-]", "_");
            String msg;
            try {
                byte[] bytes = Base64.decode(b64, Base64.DEFAULT);
                if (Build.VERSION.SDK_INT >= 29) {
                    ContentValues cv = new ContentValues();
                    cv.put(MediaStore.MediaColumns.DISPLAY_NAME, safe);
                    cv.put(MediaStore.MediaColumns.MIME_TYPE, mime);
                    cv.put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS);
                    Uri uri = getContentResolver().insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, cv);
                    try (OutputStream os = getContentResolver().openOutputStream(uri)) { os.write(bytes); }
                    msg = "Saved in Downloads: " + safe;
                } else {
                    File dir = getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS);
                    File f = new File(dir, safe);
                    try (FileOutputStream os = new FileOutputStream(f)) { os.write(bytes); }
                    msg = "Saved: " + f.getAbsolutePath();
                }
            } catch (Exception e) {
                msg = "Could not save the file";
            }
            final String m = msg;
            runOnUiThread(() -> Toast.makeText(MainActivity.this, m, Toast.LENGTH_LONG).show());
        }
    }
}
