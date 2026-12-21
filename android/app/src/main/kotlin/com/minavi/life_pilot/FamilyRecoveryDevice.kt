package com.minavi.life_pilot

import android.app.Activity
import android.content.ContentValues
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.CancellationSignal
import android.os.Environment
import android.provider.MediaStore
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyInfo
import android.security.keystore.KeyProperties
import android.util.AtomicFile
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.KeyFactory
import java.security.KeyPairGenerator
import java.security.KeyStore
import java.security.PrivateKey
import java.security.spec.MGF1ParameterSpec
import java.security.spec.X509EncodedKeySpec
import javax.crypto.Cipher
import javax.crypto.spec.OAEPParameterSpec
import javax.crypto.spec.PSource

// Only invoked by MainActivity on Android 11+. No external Activity or Intent
// can invoke this channel. Recovery backups live outside Android Auto Backup.
internal class FamilyRecoveryDevice(private val activity: Activity) {
    private val auth = BiometricManager.Authenticators.BIOMETRIC_STRONG or
        BiometricManager.Authenticators.DEVICE_CREDENTIAL
    private val parameters = OAEPParameterSpec(
        "SHA-256", "MGF1", MGF1ParameterSpec.SHA1, PSource.PSpecified.DEFAULT
    )
    private var active: CancellationSignal? = null
    private val maxBytes = 8 * 1024 * 1024

    @Suppress("DEPRECATION")
    fun handle(call: MethodCall, result: MethodChannel.Result) {
        try {
            val owner = call.argument<String>("owner").orEmpty()
            require(owner.matches(Regex("[0-9a-f]{64}(/copy-v1)?")))
            val alias = "life-pilot-family-v1:$owner"
            val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
            when (call.method) {
                "publicKey" -> {
                    check(activity.getSystemService(BiometricManager::class.java)
                        .canAuthenticate(auth) == BiometricManager.BIOMETRIC_SUCCESS)
                    if (!store.containsAlias(alias)) {
                        KeyPairGenerator.getInstance("RSA", "AndroidKeyStore").apply {
                            initialize(KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_DECRYPT)
                                .setKeySize(3072)
                                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_RSA_OAEP)
                                .setDigests(KeyProperties.DIGEST_SHA256)
                                .setUserAuthenticationRequired(true)
                                .setUserAuthenticationParameters(0, KeyProperties.AUTH_BIOMETRIC_STRONG or
                                    KeyProperties.AUTH_DEVICE_CREDENTIAL)
                                .build())
                        }.generateKeyPair()
                    }
                    val key = store.getKey(alias, null) as PrivateKey
                    val info = KeyFactory.getInstance("RSA", "AndroidKeyStore")
                        .getKeySpec(key, KeyInfo::class.java)
                    check(info.isInsideSecureHardware && info.isUserAuthenticationRequirementEnforcedBySecureHardware)
                    result.success(store.getCertificate(alias).publicKey.encoded)
                }
                "wrap" -> {
                    val secret = requireNotNull(call.argument<ByteArray>("secret"))
                    try {
                        require(secret.size == 32)
                        val encoded = requireNotNull(call.argument<ByteArray>("publicKey"))
                        require(encoded.size in 1..600)
                        val key = KeyFactory.getInstance("RSA").generatePublic(X509EncodedKeySpec(encoded))
                        require((key as java.security.interfaces.RSAPublicKey).modulus.bitLength() == 3072)
                        val cipher = Cipher.getInstance("RSA/ECB/OAEPPadding")
                        cipher.init(Cipher.ENCRYPT_MODE, key, parameters)
                        result.success(cipher.doFinal(secret))
                    } finally {
                        secret.fill(0)
                    }
                }
                "unwrap" -> {
                    check(active == null)
                    val wrapped = requireNotNull(call.argument<ByteArray>("wrapped"))
                    require(wrapped.size == 384)
                    val key = store.getKey(alias, null) as PrivateKey
                    val cipher = Cipher.getInstance("RSA/ECB/OAEPWithSHA-256AndMGF1Padding")
                    cipher.init(Cipher.DECRYPT_MODE, key, parameters)
                    val signal = CancellationSignal()
                    active = signal
                    try {
                        BiometricPrompt.Builder(activity)
                            .setTitle("確認備用裝置")
                            .setAllowedAuthenticators(auth)
                            .build().authenticate(BiometricPrompt.CryptoObject(cipher), signal,
                                activity.mainExecutor, object : BiometricPrompt.AuthenticationCallback() {
                                    override fun onAuthenticationError(code: Int, message: CharSequence) {
                                        active = null
                                        result.error("device_auth", null, null)
                                    }
                                    override fun onAuthenticationSucceeded(value: BiometricPrompt.AuthenticationResult) {
                                        active = null
                                        try {
                                            val secret = requireNotNull(value.cryptoObject?.cipher).doFinal(wrapped)
                                            try { result.success(secret) } finally { secret.fill(0) }
                                        } catch (_: Exception) {
                                            result.error("device_auth", null, null)
                                        }
                                    }
                                })
                    } catch (error: Exception) {
                        active = null
                        throw error
                    }
                }
                "saveBackup", "readBackup", "removeBackup" -> {
                    val directory = File(activity.noBackupFilesDir, "family-recovery-v1")
                    check(directory.isDirectory || directory.mkdirs())
                    val file = AtomicFile(File(directory, owner.replace('/', '_')))
                    when (call.method) {
                        "saveBackup" -> {
                            val bytes = requireNotNull(call.argument<ByteArray>("bytes"))
                            require(bytes.size in 1..maxBytes)
                            val stream = file.startWrite()
                            try {
                                stream.write(bytes)
                                file.finishWrite(stream)
                            } catch (error: Exception) {
                                file.failWrite(stream)
                                throw error
                            }
                            result.success(null)
                        }
                        "readBackup" -> {
                            val bytes = try { file.readFully() } catch (_: java.io.FileNotFoundException) { null }
                            require(bytes == null || bytes.size <= maxBytes)
                            result.success(bytes)
                        }
                        else -> { file.delete(); result.success(null) }
                    }
                }
                "saveTransferFile" -> {
                    val bytes = requireNotNull(call.argument<ByteArray>("bytes"))
                    require(bytes.size in 1..maxBytes)
                    val resolver = activity.contentResolver
                    val collection = MediaStore.Downloads.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
                    val uri = requireNotNull(resolver.insert(collection, ContentValues().apply {
                        put(MediaStore.MediaColumns.DISPLAY_NAME, "life-pilot-recovery.lpv")
                        put(MediaStore.MediaColumns.MIME_TYPE, "application/octet-stream")
                        put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                        put(MediaStore.MediaColumns.IS_PENDING, 1)
                    }))
                    try {
                        requireNotNull(resolver.openOutputStream(uri)).use { it.write(bytes) }
                        check(resolver.update(uri, ContentValues().apply {
                            put(MediaStore.MediaColumns.IS_PENDING, 0)
                        }, null, null) == 1)
                        result.success(null)
                    } catch (error: Exception) {
                        resolver.delete(uri, null, null)
                        throw error
                    }
                }
                else -> result.notImplemented()
            }
        } catch (_: Exception) {
            result.error("family_recovery_unavailable", null, null)
        }
    }

    fun close() { active?.cancel() }
}
