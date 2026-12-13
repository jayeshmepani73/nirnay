<?php
// panchang-core chandra_yallop_evaluate_evening over 2026 evenings.
declare(strict_types=1);

require __DIR__ . '/bootstrap.php';
require __DIR__ . '/locations.php';
require (getenv('PANCHANG_CORE_DIR') ?: __DIR__ . '/../../../panchang-core') . '/scripts/lib/chandra_yallop.php';

$jme = ref_jme();
$cases = [];
$base = 2461041.5;
for ($day = 0; $day < 365; $day++) {
    foreach (REF_LOCATIONS as [$label, $lat, $lon]) {
        $sunset = $base + $day + 0.5 - $lon / 360.0 + 0.25;
        foreach ([-0.002, 0.01, 0.03, 0.06] as $lag) {
            $cases[] = [$label, $day, ref_enc($lag), ref_enc(chandra_yallop_evaluate_evening($jme, $sunset, $sunset + $lag, $lat, $lon, 0.0))];
        }
    }
}
ref_write('chandra_yallop_php', $cases);
echo count($cases), PHP_EOL;
