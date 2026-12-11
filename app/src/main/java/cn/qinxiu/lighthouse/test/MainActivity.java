package cn.qinxiu.lighthouse.test;

import android.app.Activity;
import android.os.Bundle;
import android.view.View;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

// 灯塔安卓测试版：纯本地 WebView 套壳，只加载包内 assets，不申请网络权限、不连任何后端。
public class MainActivity extends Activity {
    private WebView webView;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        webView = new WebView(this);
        WebSettings settings = webView.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setAllowFileAccess(true);
        settings.setSupportZoom(false);
        settings.setBuiltInZoomControls(false);
        settings.setDisplayZoomControls(false);
        webView.setWebViewClient(new WebViewClient());
        webView.setOverScrollMode(View.OVER_SCROLL_NEVER);
        setContentView(webView);
        webView.loadUrl("file:///android_asset/index.html");
    }

    @Override
    public void onBackPressed() {
        // 先让页面处理返回（聊天页回会话列表），页面不处理再退出
        webView.evaluateJavascript(
            "(window.__lighthouseBack && window.__lighthouseBack()) ? 'handled' : 'exit'",
            value -> {
                if (value == null || value.contains("exit")) {
                    finish();
                }
            });
    }
}
