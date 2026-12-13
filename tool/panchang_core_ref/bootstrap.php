<?php
// Shared bootstrap: loads panchang-core (PANCHANG_CORE_DIR) and configures
// JME exactly as PanchangServiceProvider does, on the kernel in JME_KERNEL_PATH.
declare(strict_types=1);

ini_set('serialize_precision', '-1');
ini_set('precision', '17');
$core = getenv('PANCHANG_CORE_DIR') ?: __DIR__ . '/../../../panchang-core';
require $core . '/vendor/autoload.php';

use JmeEph\FFI\JmeEphFFI;

function ref_jme(): JmeEphFFI
{
    static $jme = null;
    if ($jme === null) {
        $kernel = getenv('JME_KERNEL_PATH') ?: __DIR__ . '/../../../astrology/data/de440.bsp';
        $lib = getenv('JME_LIBRARY_PATH');
        $jme = new JmeEphFFI($lib === false || $lib === '' ? null : $lib);
        $jme->configureEngine('JPL', dirname($kernel), basename($kernel));
        \JayeshMepani\PanchangCore\Astronomy\JmeRuntime::setTrueCitra($jme);
    }
    return $jme;
}

/// Floats travel as their shortest round-trip text.
function ref_enc(mixed $v): mixed
{
    if (is_float($v)) {
        return ['f' => is_nan($v) ? 'nan' : (is_infinite($v) ? ($v > 0 ? 'inf' : '-inf') : var_export($v, true))];
    }
    if (is_array($v)) {
        if (array_is_list($v)) {
            return array_map('ref_enc', $v);
        }
        $out = [];
        foreach ($v as $k => $x) {
            $out[] = [$k, ref_enc($x)];
        }
        return ['map' => $out];
    }
    return $v;
}
