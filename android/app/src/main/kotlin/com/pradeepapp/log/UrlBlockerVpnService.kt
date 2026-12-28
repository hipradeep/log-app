package com.pradeepapp.log

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.net.Network
import android.net.VpnService
import android.os.Build
import android.os.ParcelFileDescriptor
import androidx.core.app.NotificationCompat
import java.io.FileInputStream
import java.io.FileOutputStream
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.Inet4Address
import java.net.InetAddress
import java.util.Locale
import java.util.concurrent.ExecutorService
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

class UrlBlockerVpnService : VpnService() {

    companion object {
        const val ACTION_START = "com.pradeepapp.log.VPN_START"
        const val ACTION_STOP = "com.pradeepapp.log.VPN_STOP"
        const val ACTION_RELOAD_RULES = "com.pradeepapp.log.VPN_RELOAD_RULES"

        private const val CHANNEL_ID = BlockerManager.NOTIFICATION_CHANNEL_ID
        private const val NOTIFICATION_ID = BlockerManager.NOTIFICATION_ID

        private const val VPN_IPV4_CLIENT = "10.0.0.1"
        private const val VPN_IPV4_DNS = "10.0.0.2"
        private const val VPN_IPV6_CLIENT = "fd00:1:fd00::1"
        private const val VPN_IPV6_DNS = "fd00:1:fd00::2"

        private val DOH_IPV4_ROUTES = listOf(
            "8.8.8.8", "8.8.4.4",
            "1.1.1.1", "1.0.0.1",
            "9.9.9.9", "149.112.112.112",
            "94.140.14.14", "94.140.15.15"
        )
        private val DOH_IPV6_ROUTES = listOf(
            "2001:4860:4860::8888", "2001:4860:4860::8844",
            "2606:4700:4700::1111", "2606:4700:4700::1001"
        )

        @Volatile
        var isRunning: Boolean = false
            private set
    }

    private val runningFlag = AtomicBoolean(false)
    private var vpnInterface: ParcelFileDescriptor? = null
    private var readerThread: Thread? = null
    private var dnsExecutor: ExecutorService? = null
    private val writeLock = Any()

    @Volatile
    private var blockedDomains: Set<String> = emptySet()

    @Volatile
    private var upstreamDnsServers: List<InetAddress> = listOf(
        InetAddress.getByName("1.1.1.1"),
        InetAddress.getByName("8.8.8.8")
    )

    @Volatile
    private var activeStrictDoH: Boolean = true

    private var networkCallback: ConnectivityManager.NetworkCallback? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                stopVpn()
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_RELOAD_RULES -> {
                val prevStrict = activeStrictDoH
                reloadRules()
                if (runningFlag.get() && prevStrict != activeStrictDoH) {
                    restartTunnel()
                } else {
                    updateForegroundNotification()
                }
                return START_STICKY
            }
            else -> {
                reloadRules()
                if (!runningFlag.get()) {
                    startVpn()
                } else {
                    updateForegroundNotification()
                }
                return START_STICKY
            }
        }
    }

    private fun reloadRules() {
        blockedDomains = BlockerPrefs.getBlockedDomains(applicationContext)
        activeStrictDoH = BlockerPrefs.isStrictDoH(applicationContext)
    }

    private fun createDnsExecutor(): ThreadPoolExecutor {
        return ThreadPoolExecutor(
            2,
            4,
            30L,
            TimeUnit.SECONDS,
            LinkedBlockingQueue(64),
            { runnable ->
                Thread(runnable, "LogDnsFwd").apply { isDaemon = true }
            },
            ThreadPoolExecutor.DiscardOldestPolicy()
        ).apply { allowCoreThreadTimeOut(true) }
    }

    private fun startVpn() {
        createNotificationChannel()
        val notification = buildNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }

        registerNetworkCallback()
        refreshUpstreamDns()

        if (!establishTunnel()) {
            stopVpn()
            stopSelf()
            return
        }

        runningFlag.set(true)
        isRunning = true
        dnsExecutor = createDnsExecutor()
        readerThread = Thread(::readLoop, "LogUrlBlockerVpnReader").apply {
            isDaemon = true
            start()
        }

        BlockerManager.emitEvent(
            mapOf(
                "type" to "stateChanged",
                "status" to BlockerManager.getStatusMap(applicationContext)
            )
        )
    }

    private fun establishTunnel(): Boolean {
        return try {
            val builder = Builder()
                .setSession("LOG Focus Blocker")
                .setMtu(1500)
                .addAddress(VPN_IPV4_CLIENT, 32)
                .addDnsServer(VPN_IPV4_DNS)
                .addRoute(VPN_IPV4_DNS, 32)
                .addAddress(VPN_IPV6_CLIENT, 128)
                .addDnsServer(VPN_IPV6_DNS)
                .addRoute(VPN_IPV6_DNS, 128)

            if (activeStrictDoH) {
                for (ip in DOH_IPV4_ROUTES) {
                    try { builder.addRoute(ip, 32) } catch (_: Exception) {}
                }
                for (ip6 in DOH_IPV6_ROUTES) {
                    try { builder.addRoute(ip6, 128) } catch (_: Exception) {}
                }
            }

            try {
                builder.addDisallowedApplication(packageName)
            } catch (_: Exception) {}

            vpnInterface?.close()
            vpnInterface = builder.establish()
            vpnInterface != null
        } catch (_: Exception) {
            false
        }
    }

    private fun restartTunnel() {
        stopReaderOnly()
        if (!establishTunnel()) {
            stopVpn()
            stopSelf()
            return
        }
        runningFlag.set(true)
        isRunning = true
        dnsExecutor = createDnsExecutor()
        readerThread = Thread(::readLoop, "LogUrlBlockerVpnReader").apply {
            isDaemon = true
            start()
        }
        updateForegroundNotification()
    }

    private fun stopReaderOnly() {
        runningFlag.set(false)
        try { vpnInterface?.close() } catch (_: Exception) {}
        vpnInterface = null
        try { readerThread?.interrupt() } catch (_: Exception) {}
        readerThread = null
        try { dnsExecutor?.shutdownNow() } catch (_: Exception) {}
        dnsExecutor = null
    }

    private fun stopVpn() {
        unregisterNetworkCallback()
        stopReaderOnly()
        isRunning = false
        try {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } catch (_: Exception) {}
        BlockerManager.emitEvent(
            mapOf(
                "type" to "stateChanged",
                "status" to BlockerManager.getStatusMap(applicationContext)
            )
        )
    }

    override fun onRevoke() {
        BlockerPrefs.setMasterEnabled(applicationContext, false)
        stopVpn()
        BlockerManager.emitEvent(
            mapOf(
                "type" to "vpnRevoked",
                "status" to BlockerManager.getStatusMap(applicationContext)
            )
        )
        stopSelf()
    }

    override fun onDestroy() {
        stopVpn()
        super.onDestroy()
    }

    private fun registerNetworkCallback() {
        if (networkCallback != null) return
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return
        val callback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                refreshUpstreamDns()
            }

            override fun onLinkPropertiesChanged(
                network: Network,
                linkProperties: android.net.LinkProperties
            ) {
                refreshUpstreamDns()
            }
        }
        networkCallback = callback
        try {
            cm.registerDefaultNetworkCallback(callback)
        } catch (_: Exception) {}
    }

    private fun unregisterNetworkCallback() {
        val cb = networkCallback ?: return
        networkCallback = null
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return
        try { cm.unregisterNetworkCallback(cb) } catch (_: Exception) {}
    }

    private fun refreshUpstreamDns() {
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return
        val activeNetwork = cm.activeNetwork
        val linkProps = if (activeNetwork != null) cm.getLinkProperties(activeNetwork) else null
        val discovered = linkProps?.dnsServers
            ?.filterIsInstance<Inet4Address>()
            ?.filter { it.hostAddress != VPN_IPV4_DNS }
            .orEmpty()
        upstreamDnsServers = if (discovered.isNotEmpty()) {
            discovered
        } else {
            listOf(InetAddress.getByName("1.1.1.1"), InetAddress.getByName("8.8.8.8"))
        }
    }

    private fun readLoop() {
        val fd = vpnInterface?.fileDescriptor ?: return
        val input = FileInputStream(fd)
        val output = FileOutputStream(fd)
        val buffer = ByteArray(32767)

        while (runningFlag.get() && !Thread.currentThread().isInterrupted) {
            val length = try {
                input.read(buffer)
            } catch (_: Exception) {
                break
            }
            if (length <= 0) continue

            val version = (buffer[0].toInt() shr 4) and 0x0F
            if (version == 4) {
                handleIpv4Packet(buffer, length, output)
            } else if (version == 6) {
                handleIpv6Packet(buffer, length, output)
            }
        }
    }

    private fun handleIpv4Packet(packet: ByteArray, length: Int, output: FileOutputStream) {
        if (length < 28) return
        val ihl = (packet[0].toInt() and 0x0F) * 4
        if (ihl < 20 || length < ihl + 8) return
        val protocol = packet[9].toInt() and 0xFF
        // Drop TCP/UDP DoH/DoT probes routed to known public resolver IPs when strictDoH is enabled.
        if (protocol != 17) return

        val dstPort = readUInt16(packet, ihl + 2)
        if (dstPort != 53) return

        val udpLength = readUInt16(packet, ihl + 4)
        val dnsOffset = ihl + 8
        val dnsLength = minOf(udpLength - 8, length - dnsOffset)
        if (dnsLength < 12) return

        val srcIp = packet.copyOfRange(12, 16)
        val dstIp = packet.copyOfRange(16, 20)
        val srcPort = readUInt16(packet, ihl)
        val dnsQuery = packet.copyOfRange(dnsOffset, dnsOffset + dnsLength)

        processDnsQuery(
            isIpv6 = false,
            srcIp = srcIp,
            dstIp = dstIp,
            srcPort = srcPort,
            dstPort = dstPort,
            dnsQuery = dnsQuery,
            output = output
        )
    }

    private fun handleIpv6Packet(packet: ByteArray, length: Int, output: FileOutputStream) {
        if (length < 48) return
        val nextHeader = packet[6].toInt() and 0xFF
        if (nextHeader != 17) return

        val ipHeaderLen = 40
        val dstPort = readUInt16(packet, ipHeaderLen + 2)
        if (dstPort != 53) return

        val udpLength = readUInt16(packet, ipHeaderLen + 4)
        val dnsOffset = ipHeaderLen + 8
        val dnsLength = minOf(udpLength - 8, length - dnsOffset)
        if (dnsLength < 12) return

        val srcIp = packet.copyOfRange(8, 24)
        val dstIp = packet.copyOfRange(24, 40)
        val srcPort = readUInt16(packet, ipHeaderLen)
        val dnsQuery = packet.copyOfRange(dnsOffset, dnsOffset + dnsLength)

        processDnsQuery(
            isIpv6 = true,
            srcIp = srcIp,
            dstIp = dstIp,
            srcPort = srcPort,
            dstPort = dstPort,
            dnsQuery = dnsQuery,
            output = output
        )
    }

    private fun processDnsQuery(
        isIpv6: Boolean,
        srcIp: ByteArray,
        dstIp: ByteArray,
        srcPort: Int,
        dstPort: Int,
        dnsQuery: ByteArray,
        output: FileOutputStream
    ) {
        val domain = parseDnsQuestionDomain(dnsQuery)
        if (domain != null && isDomainBlocked(domain)) {
            val blockedReply = buildNxDomainResponse(dnsQuery)
            val responsePacket = if (isIpv6) {
                buildIpv6UdpPacket(dstIp, srcIp, dstPort, srcPort, blockedReply)
            } else {
                buildIpv4UdpPacket(dstIp, srcIp, dstPort, srcPort, blockedReply)
            }
            writePacket(output, responsePacket)
            BlockerManager.notifyBlocked(applicationContext, domain)
            return
        }

        val executor = dnsExecutor ?: return
        try {
            executor.execute {
                val replyPayload = forwardDnsQuery(dnsQuery) ?: return@execute
                val responsePacket = if (isIpv6) {
                    buildIpv6UdpPacket(dstIp, srcIp, dstPort, srcPort, replyPayload)
                } else {
                    buildIpv4UdpPacket(dstIp, srcIp, dstPort, srcPort, replyPayload)
                }
                writePacket(output, responsePacket)
            }
        } catch (_: Exception) {}
    }

    private fun writePacket(output: FileOutputStream, packet: ByteArray) {
        synchronized(writeLock) {
            try {
                output.write(packet)
            } catch (_: Exception) {}
        }
    }

    private fun isDomainBlocked(queryDomain: String): Boolean {
        val set = blockedDomains
        if (set.isEmpty()) return false
        var candidate = queryDomain.lowercase(Locale.US).trimEnd('.')
        while (candidate.isNotEmpty()) {
            if (set.contains(candidate)) return true
            val dot = candidate.indexOf('.')
            if (dot == -1) break
            candidate = candidate.substring(dot + 1)
        }
        return false
    }

    private fun parseDnsQuestionDomain(dns: ByteArray): String? {
        if (dns.size < 13) return null
        val qdCount = readUInt16(dns, 4)
        if (qdCount <= 0) return null

        val sb = StringBuilder()
        var offset = 12
        var jumps = 0
        while (offset < dns.size && jumps < 16) {
            val len = dns[offset].toInt() and 0xFF
            if (len == 0) break
            if ((len and 0xC0) == 0xC0) {
                if (offset + 1 >= dns.size) return null
                offset = ((len and 0x3F) shl 8) or (dns[offset + 1].toInt() and 0xFF)
                jumps++
                continue
            }
            if (offset + 1 + len > dns.size) return null
            if (sb.isNotEmpty()) sb.append('.')
            for (i in 0 until len) {
                sb.append((dns[offset + 1 + i].toInt() and 0xFF).toChar())
            }
            offset += 1 + len
        }
        val result = sb.toString().lowercase(Locale.US)
        return result.ifEmpty { null }
    }

    private fun buildNxDomainResponse(query: ByteArray): ByteArray {
        val qEnd = findQuestionEnd(query)
        val respLen = if (qEnd in 12..query.size) qEnd else query.size
        val resp = query.copyOf(respLen)
        // Flags: QR=1, AA=1, RD=copied, RA=1, RCODE=3 (NXDOMAIN)
        val rd = resp[2].toInt() and 0x01
        resp[2] = (0x84 or rd).toByte()
        resp[3] = 0x83.toByte()
        // Zero out ANCOUNT, NSCOUNT, ARCOUNT
        resp[6] = 0; resp[7] = 0
        resp[8] = 0; resp[9] = 0
        resp[10] = 0; resp[11] = 0
        return resp
    }

    private fun findQuestionEnd(dns: ByteArray): Int {
        var offset = 12
        while (offset < dns.size) {
            val len = dns[offset].toInt() and 0xFF
            if (len == 0) {
                offset += 1
                break
            }
            if ((len and 0xC0) == 0xC0) {
                offset += 2
                break
            }
            offset += 1 + len
        }
        return (offset + 4).coerceAtMost(dns.size)
    }

    private fun forwardDnsQuery(query: ByteArray): ByteArray? {
        val servers = upstreamDnsServers
        for (server in servers) {
            var socket: DatagramSocket? = null
            try {
                socket = DatagramSocket()
                if (!protect(socket)) continue
                socket.soTimeout = 2500
                val outPacket = DatagramPacket(query, query.size, server, 53)
                socket.send(outPacket)

                val recvBuf = ByteArray(4096)
                val inPacket = DatagramPacket(recvBuf, recvBuf.size)
                socket.receive(inPacket)
                return recvBuf.copyOf(inPacket.length)
            } catch (_: Exception) {
                // Try next upstream DNS server
            } finally {
                try { socket?.close() } catch (_: Exception) {}
            }
        }
        return null
    }

    private fun buildIpv4UdpPacket(
        srcIp: ByteArray,
        dstIp: ByteArray,
        srcPort: Int,
        dstPort: Int,
        payload: ByteArray
    ): ByteArray {
        val udpLen = 8 + payload.size
        val totalLen = 20 + udpLen
        val packet = ByteArray(totalLen)

        packet[0] = 0x45.toByte() // IPv4, IHL=5 (20 bytes)
        packet[1] = 0
        writeUInt16(packet, 2, totalLen)
        writeUInt16(packet, 4, 0)
        writeUInt16(packet, 6, 0x4000) // Don't Fragment
        packet[8] = 64.toByte() // TTL
        packet[9] = 17.toByte() // UDP
        System.arraycopy(srcIp, 0, packet, 12, 4)
        System.arraycopy(dstIp, 0, packet, 16, 4)
        writeUInt16(packet, 10, ipv4HeaderChecksum(packet, 20))

        writeUInt16(packet, 20, srcPort)
        writeUInt16(packet, 22, dstPort)
        writeUInt16(packet, 24, udpLen)
        writeUInt16(packet, 26, 0) // Optional for IPv4 UDP
        System.arraycopy(payload, 0, packet, 28, payload.size)
        return packet
    }

    private fun buildIpv6UdpPacket(
        srcIp: ByteArray,
        dstIp: ByteArray,
        srcPort: Int,
        dstPort: Int,
        payload: ByteArray
    ): ByteArray {
        val udpLen = 8 + payload.size
        val totalLen = 40 + udpLen
        val packet = ByteArray(totalLen)

        packet[0] = 0x60.toByte() // IPv6
        writeUInt16(packet, 4, udpLen)
        packet[6] = 17.toByte() // Next Header = UDP
        packet[7] = 64.toByte() // Hop Limit
        System.arraycopy(srcIp, 0, packet, 8, 16)
        System.arraycopy(dstIp, 0, packet, 24, 16)

        writeUInt16(packet, 40, srcPort)
        writeUInt16(packet, 42, dstPort)
        writeUInt16(packet, 44, udpLen)
        System.arraycopy(payload, 0, packet, 48, payload.size)

        val checksum = ipv6UdpChecksum(srcIp, dstIp, packet, 40, udpLen)
        writeUInt16(packet, 46, if (checksum == 0) 0xFFFF else checksum)
        return packet
    }

    private fun ipv4HeaderChecksum(header: ByteArray, length: Int): Int {
        var sum = 0
        var i = 0
        while (i < length) {
            if (i != 10) {
                sum += readUInt16(header, i)
            }
            i += 2
        }
        while ((sum shr 16) != 0) {
            sum = (sum and 0xFFFF) + (sum shr 16)
        }
        return sum.inv() and 0xFFFF
    }

    private fun ipv6UdpChecksum(
        srcIp: ByteArray,
        dstIp: ByteArray,
        packet: ByteArray,
        udpOffset: Int,
        udpLen: Int
    ): Int {
        var sum = 0
        for (i in 0 until 16 step 2) sum += readUInt16(srcIp, i)
        for (i in 0 until 16 step 2) sum += readUInt16(dstIp, i)
        sum += (udpLen shr 16) and 0xFFFF
        sum += udpLen and 0xFFFF
        sum += 17 // Next Header UDP
        var i = 0
        while (i + 1 < udpLen) {
            sum += readUInt16(packet, udpOffset + i)
            i += 2
        }
        if (udpLen % 2 == 1) {
            sum += (packet[udpOffset + udpLen - 1].toInt() and 0xFF) shl 8
        }
        while ((sum shr 16) != 0) {
            sum = (sum and 0xFFFF) + (sum shr 16)
        }
        return sum.inv() and 0xFFFF
    }

    private fun readUInt16(buf: ByteArray, offset: Int): Int =
        ((buf[offset].toInt() and 0xFF) shl 8) or (buf[offset + 1].toInt() and 0xFF)

    private fun writeUInt16(buf: ByteArray, offset: Int, value: Int) {
        buf[offset] = ((value shr 8) and 0xFF).toByte()
        buf[offset + 1] = (value and 0xFF).toByte()
    }

    private fun createNotificationChannel() {
        BlockerManager.createNotificationChannel(applicationContext)
    }

    private fun buildNotification(): Notification {
        return BlockerManager.buildStaticNotification(applicationContext)
    }

    private fun updateForegroundNotification() {
        if (!runningFlag.get()) return
        BlockerManager.showStaticNotification(applicationContext)
    }
}
