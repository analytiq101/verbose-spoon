package com.minibrowser.app

import android.app.Activity
import android.graphics.Color
import android.os.Bundle
import android.util.Log
import android.widget.TextView
import org.mozilla.geckoview.GeckoRuntime
import org.mozilla.geckoview.GeckoSession
import org.mozilla.geckoview.GeckoView
import java.io.BufferedReader
import java.io.InputStreamReader
import java.net.InetAddress
import java.net.ServerSocket
import java.net.Socket
import org.json.JSONObject
import java.nio.charset.StandardCharsets
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Standalone diagnostic Activity. This is not MiniBrowser's Activity and is never
 * copied into the production browser. It serves a controlled local page and records
 * whether GeckoView actually requests or cancels a matching script resource.
 */
class LeafShieldRuntimeProbeActivity : Activity() {
    private var runtime: GeckoRuntime? = null
    private var session: GeckoSession? = null
    private var server: ServerSocket? = null
    private val running = AtomicBoolean(false)
    @Volatile private var blockedRequestReached = false
    @Volatile private var allowedRequestReached = false
    @Volatile private var blockedReport: String? = null
    @Volatile private var allowedReport: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val view = GeckoView(this)
        setContentView(view)

        try {
            val localServer = startProbeServer()
            val sharedRuntime = GeckoRuntime.create(this)
            runtime = sharedRuntime

            sharedRuntime.webExtensionController
                .ensureBuiltIn(
                    "resource://android/assets/leafshield-probe/",
                    "leafshield-probe@analytiq.local"
                )
                .accept(
                    { extension ->
                        if (extension == null) {
                            fail("GeckoView returned no probe extension")
                        } else {
                            runOnUiThread {
                                try {
                                    val newSession = GeckoSession()
                                    newSession.setContentDelegate(object : GeckoSession.ContentDelegate {})
                                    newSession.open(sharedRuntime)
                                    session = newSession
                                    view.setSession(newSession)
                                    newSession.loadUri("http://127.0.0.1:${localServer.localPort}/")
                                    Log.i(TAG, "PROBE_STARTED extension=${extension.id} port=${localServer.localPort}")
                                } catch (error: Throwable) {
                                    fail("session-start-error")
                                }
                            }
                        }
                    },
                    { error ->
                        fail(if (error == null) "extension-install-null-error" else "extension-install-error")
                    }
                )
        } catch (error: Throwable) {
            fail("probe-setup-error")
        }
    }

    private fun startProbeServer(): ServerSocket {
        val socket = ServerSocket(0, 16, InetAddress.getByName("127.0.0.1"))
        server = socket
        running.set(true)
        Thread({
            while (running.get()) {
                try {
                    val client = socket.accept()
                    Thread({ handleClient(client) }, "LeafShieldProbeClient").start()
                } catch (_: Throwable) {
                    if (running.get()) Log.e(TAG, "PROBE_SERVER_ACCEPT_ERROR")
                }
            }
        }, "LeafShieldProbeServer").start()
        return socket
    }

    private fun handleClient(client: Socket) {
        client.use { connection ->
            try {
                val reader = BufferedReader(InputStreamReader(connection.getInputStream(), StandardCharsets.US_ASCII))
                val requestLine = reader.readLine() ?: return
                while (true) {
                    val header = reader.readLine() ?: break
                    if (header.isEmpty()) break
                }
                val path = requestLine.split(" ").getOrNull(1) ?: "/"
                val body: String
                val contentType: String

                when {
                    path == "/" -> {
                        contentType = "text/html; charset=utf-8"
                        body = """<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>LeafShield runtime probe</title>
<style>body{font:16px system-ui,sans-serif;background:#101719;color:#e6f3f1;padding:22px}h2{color:#5eead4}section{background:#1b2629;border-radius:12px;padding:14px;margin:12px 0}pre{white-space:pre-wrap;overflow-wrap:anywhere}</style>
<h2>LeafShield GeckoView runtime test</h2><p>This isolated test checks one blocked script and one allowed control script.</p>
<section><b>Blocked test resource</b><pre id="blocked">Waiting for browser request…</pre></section>
<section><b>Allowed control resource</b><pre id="allowed">Waiting for browser request…</pre></section>
<section><b>Overall result</b><pre id="overall">RUNNING — do not close this screen yet.</pre></section>
<script>
function report(which,result){document.getElementById(which).textContent=result;fetch('/report?which='+which+'&result='+result).catch(()=>{});}
</script>
<script src="/blocked.js" onload="report('blocked','LOADED — FAIL: matching request was not cancelled')" onerror="report('blocked','CANCELLED — pending server-side confirmation')"></script>
<script src="/allowed.js" onload="report('allowed','LOADED — expected')" onerror="report('allowed','ERROR — FAIL: control request did not load')"></script>
<script>
let elapsed=0;const poll=setInterval(async()=>{elapsed+=500;try{const r=await fetch('/status',{cache:'no-store'});const s=await r.json();
if(s.blockedReport){document.getElementById('blocked').textContent=s.blockedReport.toUpperCase()+(s.blockedRequestReached?' — server received request':' — server did not receive request');}
if(s.allowedReport){document.getElementById('allowed').textContent=s.allowedReport.toUpperCase()+(s.allowedRequestReached?' — server received request':' — server did not receive request');}
if(s.blockedReport&&s.allowedReport){const pass=s.blockedReport==='cancelled'&&!s.blockedRequestReached&&s.allowedReport==='loaded'&&s.allowedRequestReached;document.getElementById('overall').textContent=pass?'PASS — GeckoView cancelled the matching request and allowed the control request.':'FAIL — see the two test results above.';clearInterval(poll);}
else if(elapsed>=15000){document.getElementById('overall').textContent='INCOMPLETE — timed out waiting for browser reports. This is not a pass.';clearInterval(poll);}
}catch(e){}},500);
</script>"""
                    }
                    path.startsWith("/blocked.js") -> {
                        blockedRequestReached = true
                        contentType = "application/javascript"
                        body = "window.leafShieldBlockedScriptExecuted = true;"
                    }
                    path.startsWith("/allowed.js") -> {
                        allowedRequestReached = true
                        contentType = "application/javascript"
                        body = "window.leafShieldAllowedScriptExecuted = true;"
                    }
                    path == "/status" -> {
                        contentType = "application/json"
                        val blockedJson = blockedReport?.let { JSONObject.quote(it) } ?: "null"
                        val allowedJson = allowedReport?.let { JSONObject.quote(it) } ?: "null"
                        body = """{"blockedRequestReached":$blockedRequestReached,"allowedRequestReached":$allowedRequestReached,"blockedReport":$blockedJson,"allowedReport":$allowedJson}"""
                    }
                    path.startsWith("/report?") -> {
                        val query = path.substringAfter("?", "")
                        val fields = query.split("&").associate {
                            it.substringBefore("=") to it.substringAfter("=", "")
                        }
                        if (fields["which"] == "blocked") blockedReport = fields["result"]
                        if (fields["which"] == "allowed") allowedReport = fields["result"]
                        Log.i(TAG, "PROBE_REPORT which=${fields["which"]} result=${fields["result"]}")
                        Log.i(TAG, "PROBE_STATUS blockedReached=$blockedRequestReached allowedReached=$allowedRequestReached blockedReport=$blockedReport allowedReport=$allowedReport")
                        if (blockedReport != null && allowedReport != null) {
                            val passed = blockedReport == "cancelled" &&
                                !blockedRequestReached &&
                                allowedReport == "loaded" &&
                                allowedRequestReached
                            Log.i(TAG, if (passed) "LEAFSHIELD_RUNTIME_PROBE_PASS" else
                                "LEAFSHIELD_RUNTIME_PROBE_FAIL blockedReached=$blockedRequestReached allowedReached=$allowedRequestReached blockedReport=$blockedReport allowedReport=$allowedReport")
                        }
                        contentType = "text/plain"
                        body = "ok"
                    }
                    else -> {
                        contentType = "text/plain"
                        body = "not found"
                    }
                }

                val bytes = body.toByteArray(StandardCharsets.UTF_8)
                val output = connection.getOutputStream()
                val header = "HTTP/1.1 200 OK\r\nContent-Type: $contentType\r\nContent-Length: ${bytes.size}\r\nConnection: close\r\nAccess-Control-Allow-Origin: *\r\n\r\n"
                output.write(header.toByteArray(StandardCharsets.US_ASCII))
                output.write(bytes)
                output.flush()
            } catch (_: Throwable) {
                Log.e(TAG, "PROBE_SERVER_CLIENT_ERROR")
            }
        }
    }

    private fun fail(category: String) {
        Log.e(TAG, "LEAFSHIELD_RUNTIME_PROBE_SETUP_FAIL category=$category")
        runOnUiThread {
            if (!isFinishing && !isDestroyed) {
                val report = TextView(this)
                report.text = "LeafShield runtime probe could not start.\\n\\n$category\\n\\nThis is a setup failure, not a pass."
                report.textSize = 18f
                report.setTextColor(Color.WHITE)
                report.setBackgroundColor(Color.rgb(16, 23, 25))
                report.setPadding(32, 48, 32, 48)
                setContentView(report)
            }
        }
    }

    override fun onDestroy() {
        running.set(false)
        try { server?.close() } catch (_: Throwable) {}
        try { session?.close() } catch (_: Throwable) {}
        try { runtime?.shutdown() } catch (_: Throwable) {}
        super.onDestroy()
    }

    companion object {
        private const val TAG = "LeafShieldRuntimeProbe"
    }
}
