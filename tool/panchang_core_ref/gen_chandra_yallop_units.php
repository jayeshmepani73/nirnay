<?php
// panchang-core chandra_yallop helper functions over a fixed random grid.
declare(strict_types=1);

require __DIR__ . '/bootstrap.php';
require __DIR__ . '/locations.php';
require (getenv('PANCHANG_CORE_DIR') ?: __DIR__ . '/../../../panchang-core') . '/scripts/lib/chandra_yallop.php';

use JmeEph\FFI\JmeEphFFI;

mt_srand(20260101);
function u(float $a, float $b): float
{
    return $a + ($b - $a) * (mt_rand() / mt_getrandmax());
}
function pick(array $xs): mixed
{
    return $xs[mt_rand(0, count($xs) - 1)];
}

$jme = ref_jme();
$norm = [];
foreach ([0.0, -0.0, 360.0, -360.0, 720.5, -1e-300, 1e-300, 359.99999999999994, -45.25, 1e17] as $a) {
    $norm[] = [ref_enc($a), ref_enc(chandra_yallop_norm_deg($a))];
}
for ($i = 0; $i < 30; $i++) {
    $a = u(-1e4, 1e4);
    $norm[] = [ref_enc($a), ref_enc(chandra_yallop_norm_deg($a))];
}
$geo = [];
for ($i = 0; $i < 120; $i++) {
    $j = u(2461041.5, 2461406.5);
    $b = pick([JmeEphFFI::JME_BODY_SUN, JmeEphFFI::JME_BODY_MOON, JmeEphFFI::JME_BODY_MARS]);
    $lo = u(-180, 180);
    $eq = chandra_yallop_equatorial($jme, $j, $b);
    $ec = chandra_yallop_ecliptic($jme, $j, $b);
    $geo[] = [ref_enc([$j, $b, $lo]), ref_enc($eq), ref_enc($ec), ref_enc(chandra_yallop_lst_deg($jme, $j, $lo)),
        ref_enc(chandra_yallop_pheno_moon($jme, $j)), ref_enc(chandra_yallop_directed_waxing($jme, $j))];
}
$pure = [];
for ($i = 0; $i < 200; $i++) {
    $v = [u(0, 360), u(-90, 90), u(0.0015, 0.003), u(0, 360), pick([u(-89, 89), 90.0, -90.0, 0.0]),
        pick([0.0, 1200.5, -50.0]), u(0, 360), u(-90, 90), pick([u(350000, 410000), 0.5, 1.0, 3000.0]),
        u(-90, 90), u(0, 180), u(-1, 2)];
    $pure[] = [ref_enc($v), ref_enc(chandra_yallop_wgs84_rho($v[4], $v[5])),
        ref_enc(chandra_yallop_topocentric_moon($v[0], $v[1], $v[2], $v[3], $v[4], $v[5])),
        ref_enc(chandra_yallop_alt_az($v[0], $v[1], $v[3], $v[4])),
        ref_enc(chandra_yallop_angular_sep_deg($v[0], $v[1], $v[6], $v[7])),
        ref_enc(chandra_yallop_sd_geocentric_arcmin($v[8])),
        ref_enc(chandra_yallop_width_prime_arcmin($v[8], $v[9], $v[10])),
        ref_enc(chandra_yallop_poly_arcv_deg($v[11]))];
}
$cls = [];
$qs = [0.216, 0.2160000001, -0.014, -0.16, -0.232, -0.293, -0.3, 1.0];
for ($i = 0; $i < 20; $i++) {
    $qs[] = u(-0.5, 0.5);
}
foreach ($qs as $q) {
    foreach (['A', 'b', 'C', 'd', 'E', '', 'ab'] as $c) {
        foreach ([false, true] as $g) {
            $cls[] = [ref_enc([$q, $c, $g]), ref_enc(chandra_yallop_classify_q($q)),
                ref_enc(chandra_yallop_min_q_for_category($c)), chandra_yallop_passes($q, $c, $g),
                ref_enc(chandra_yallop_q_boundary_margin($q, $c)),
                chandra_yallop_coordinate_consistency_sensitivity($q),
                chandra_yallop_coordinate_consistency_sensitivity($q, 0.1)];
        }
    }
}
$consts = ref_enc([CHANDRA_YALLOP_WGS84_A_KM, CHANDRA_YALLOP_WGS84_F, CHANDRA_YALLOP_AU_KM,
    CHANDRA_YALLOP_MOON_RADIUS_FACTOR, CHANDRA_YALLOP_DANJON_ARCL_DEG, CHANDRA_YALLOP_POLY_C0,
    CHANDRA_YALLOP_POLY_C1, CHANDRA_YALLOP_POLY_C2, CHANDRA_YALLOP_POLY_C3, chandra_yallop_base_flags()]);
ref_write('chandra_yallop_units_php', ['consts' => $consts, 'norm' => $norm, 'geo' => $geo, 'pure' => $pure, 'classify' => $cls]);
echo count($pure), PHP_EOL;
