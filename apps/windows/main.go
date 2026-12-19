// SFC Security Dashboard as a Windows app.
// Opens the live dashboard (https://stellenboschfc-security.github.io/SFC-Dashboard/) in its own window
// using Microsoft Edge WebView2 (built into Windows 10 and 11). Changes on the website show up in the app
// straight away (F5 reloads). Offline use works through the website's own service worker.
package main

import (
	"os"
	"path/filepath"

	"github.com/jchv/go-webview2"
)

const home = "https://stellenboschfc-security.github.io/SFC-Dashboard/"

func main() {
	data := filepath.Join(os.Getenv("LOCALAPPDATA"), "SFC Security")
	_ = os.MkdirAll(data, 0o755)
	w := webview2.NewWithOptions(webview2.WebViewOptions{
		Debug:     false,
		AutoFocus: true,
		DataPath:  data,
		WindowOptions: webview2.WindowOptions{
			Title:  "SFC Security Dashboard",
			Width:  1440,
			Height: 900,
			IconId: 1,
			Center: true,
		},
	})
	if w == nil {
		// WebView2 is missing (very old Windows 10): open the website in the browser instead.
		openBrowser(home)
		return
	}
	defer w.Destroy()
	w.Init(`window.SFCApp='windows';`)
	w.Navigate(home)
	w.Run()
}
