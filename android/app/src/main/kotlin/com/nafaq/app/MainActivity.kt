package com.nafaq.app

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.net.VpnService
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * جسر بين الواجهة (Flutter) وأندرويد:
 * - prepare: بيطلب إذن الـVPN الحقيقي من النظام.
 * - start / stop / status: بيشغّل ويوقف خدمة الـVPN.
 * - pickFile: بيفتح منتقي ملفات أندرويد ويرجّع اسم الملف ومحتواه.
 */
class MainActivity : FlutterActivity() {

    private var pendingPrepare: MethodChannel.Result? = null
    private var pendingPick: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "prepare" -> prepareVpn(result)
                    "start" -> {
                        TunnelVpnService.start(this)
                        result.success(true)
                    }
                    "stop" -> {
                        TunnelVpnService.stop(this)
                        result.success(!TunnelVpnService.isRunning)
                    }
                    "status" -> result.success(TunnelVpnService.isRunning)
                    "pickFile" -> pickConfigFile(result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun prepareVpn(result: MethodChannel.Result) {
        val intent = VpnService.prepare(this)
        if (intent == null) {
            // الإذن ممنوح من قبل.
            result.success(true)
            return
        }
        pendingPrepare?.success(false)
        pendingPrepare = result
        try {
            startActivityForResult(intent, REQ_VPN)
        } catch (e: Exception) {
            pendingPrepare = null
            result.error("vpn_prepare_failed", e.message ?: "مش قادر أطلب إذن الـVPN", null)
        }
    }

    private fun pickConfigFile(result: MethodChannel.Result) {
        pendingPick?.success(null)
        pendingPick = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            putExtra(
                Intent.EXTRA_MIME_TYPES,
                arrayOf(
                    "application/json",
                    "application/octet-stream",
                    "text/plain",
                    "application/x-openvpn-profile"
                )
            )
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        try {
            startActivityForResult(Intent.createChooser(intent, "اختار ملف الإعداد"), REQ_PICK)
        } catch (e: Exception) {
            pendingPick = null
            result.error("pick_failed", e.message ?: "مش قادر أفتح منتقي الملفات", null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        when (requestCode) {
            REQ_VPN -> {
                val callback = pendingPrepare
                pendingPrepare = null
                callback?.success(resultCode == Activity.RESULT_OK)
                return
            }
            REQ_PICK -> {
                val callback = pendingPick
                pendingPick = null
                val uri: Uri? = data?.data
                if (resultCode != Activity.RESULT_OK || uri == null) {
                    callback?.success(null)
                    return
                }
                try {
                    callback?.success(readPickedFile(uri))
                } catch (e: Exception) {
                    callback?.error("read_failed", e.message ?: "مش قادر أقرأ الملف", null)
                }
                return
            }
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    private fun readPickedFile(uri: Uri): Map<String, Any?> {
        var name = "config"
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { cursor ->
            if (cursor.moveToFirst()) {
                val index = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (index >= 0 && !cursor.isNull(index)) {
                    val value = cursor.getString(index)
                    if (!value.isNullOrBlank()) name = value
                }
            }
        }
        val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() } ?: ByteArray(0)
        val capped = if (bytes.size > MAX_BYTES) bytes.copyOf(MAX_BYTES) else bytes
        return mapOf(
            "name" to name,
            "content" to String(capped, Charsets.UTF_8),
            "size" to bytes.size
        )
    }

    companion object {
        private const val CHANNEL = "nafaq/vpn"
        private const val REQ_VPN = 4711
        private const val REQ_PICK = 4712
        private const val MAX_BYTES = 512 * 1024
    }
}
