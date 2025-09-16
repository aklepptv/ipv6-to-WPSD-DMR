<?php
/**
 * WPSD / Pi-Star Dashboard IPv6 Drop‑in
 * -------------------------------------
 * Drop this file into your dashboard include path (e.g., /var/www/dashboard/include/)
 * and include it from your index.php or header file:
 *    require_once __DIR__ . '/include/ip_addresses.php';
 * Then render the widget where you want the IPs to appear:
 *    wpsd_render_ip_widget();
 *
 * This is read‑only, parses output from `ip` command, and shows IPv4 + IPv6 (global) for the active interface.
 * It prefers wlan0, then eth0, but auto‑detects the default route if those aren’t present.
 */

function wpsd_sh($cmd) {
    $allowed = ['ip', 'awk', 'sed', 'cut', 'head', 'tr', 'grep'];
    $first = strtok($cmd, " \t\n");
    if (!in_array($first, $allowed, true)) {
        return '';
    }
    $out = @shell_exec($cmd . ' 2>/dev/null');
    return is_string($out) ? trim($out) : '';
}

function wpsd_html($s) {
    return htmlspecialchars((string)$s, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
}

function wpsd_detect_default_iface_v6() {
    $line = wpsd_sh("ip -6 route show default | head -n1");
    if (preg_match('/dev\s+(\S+)/', $line, $m)) {
        return $m[1];
    }
    return '';
}

function wpsd_detect_default_iface_v4() {
    $line = wpsd_sh("ip -4 route show default | head -n1");
    if (preg_match('/dev\s+(\S+)/', $line, $m)) {
        return $m[1];
    }
    return '';
}

function wpsd_list_ifaces() {
    $out = wpsd_sh("ip -o link show | awk -F': ' '{print $2}' | cut -d'@' -f1");
    $ifs = array_filter(array_map('trim', explode("\n", $out)));
    $ifs = array_values(array_filter($ifs, function($i){ return $i !== 'lo'; }));
    return $ifs;
}

function wpsd_get_ipv4($iface) {
    $out = wpsd_sh("ip -4 -o addr show dev " . escapeshellarg($iface) . " | awk '{print $4}' | cut -d'/' -f1 | head -n1");
    return $out ?: '';
}

function wpsd_get_ipv6_global($iface) {
    $out = wpsd_sh("ip -6 -o addr show dev " . escapeshellarg($iface) . " scope global | awk '{print $4}' | cut -d'/' -f1 | head -n1");
    return $out ?: '';
}

function wpsd_pick_iface($preferred = ['wlan0','eth0']) {
    foreach ($preferred as $p) {
        if (in_array($p, wpsd_list_ifaces(), true)) return $p;
    }
    $def6 = wpsd_detect_default_iface_v6();
    if ($def6) return $def6;
    $def4 = wpsd_detect_default_iface_v4();
    if ($def4) return $def4;
    $ifs = wpsd_list_ifaces();
    return $ifs ? $ifs[0] : '';
}

function wpsd_get_ip_addresses($iface = '') {
    $iface = $iface ?: wpsd_pick_iface();
    if (!$iface) {
        return ['iface' => '', 'ipv4' => '', 'ipv6' => ''];
    }
    return [
        'iface' => $iface,
        'ipv4'  => wpsd_get_ipv4($iface),
        'ipv6'  => wpsd_get_ipv6_global($iface),
    ];
}

function wpsd_render_ip_widget($iface = '') {
    $a = wpsd_get_ip_addresses($iface);
    $iface = $a['iface'];
    $ipv4  = $a['ipv4'];
    $ipv6  = $a['ipv6'];

    echo "\n<!-- WPSD IPv6 IP widget start -->\n";
    echo '<div style="display:flex;flex-direction:column;gap:.25rem;padding:.5rem .75rem;border:1px solid #ddd;border-radius:10px;background:#fafafa;max-width:420px">';
    echo '<div style="font-weight:600;margin-bottom:.25rem">Network Addresses ';
    if ($iface) {
        echo '<span style="font-weight:400;color:#666">(' . wpsd_html($iface) . ')</span>';
    }
    echo '</div>';

    echo '<div>IPv4: <span style="font-family:monospace">' . ($ipv4 ? wpsd_html($ipv4) : '<em>—</em>') . '</span></div>';
    echo '<div>IPv6: <span style="font-family:monospace">' . ($ipv6 ? wpsd_html($ipv6) : '<em>—</em>') . '</span></div>';

    $def6 = wpsd_sh("ip -6 route show default | head -n1");
    if ($def6) {
        $def6 = preg_replace('/\s+/', ' ', trim($def6));
        echo '<div style="color:#666;font-size:.9em">v6 default: <span style="font-family:monospace">' . wpsd_html($def6) . '</span></div>';
    }

    echo '</div>';
    echo "\n<!-- WPSD IPv6 IP widget end -->\n";
}

if (basename(__FILE__) === basename($_SERVER['SCRIPT_FILENAME'] ?? '')) {
    header('Content-Type: text/html; charset=utf-8');
    echo '<!doctype html><meta charset="utf-8"><title>WPSD IP Widget</title><body style="font-family:system-ui,Segoe UI,Roboto,Helvetica,Arial,sans-serif;padding:1rem">';
    wpsd_render_ip_widget();
    echo '</body>';
}
?>
