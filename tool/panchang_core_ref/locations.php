<?php
// Same locations as test/dedup/compare_support.dart.
declare(strict_types=1);

const REF_LOCATIONS = [
    ['Bhuj', 23.2472446, 69.668339, 'Asia/Kolkata'],
    ['Delhi', 28.6139, 77.209, 'Asia/Kolkata'],
    ['Chennai', 13.0827, 80.2707, 'Asia/Kolkata'],
    ['London', 51.5074, -0.1278, 'Europe/London'],
    ['NewYork', 40.7128, -74.006, 'America/New_York'],
    ['Sydney', -33.8688, 151.2093, 'Australia/Sydney'],
];

function ref_write(string $name, array $cases): void
{
    $dir = __DIR__ . '/../../test/fixtures/dedup';
    if (!is_dir($dir)) {
        mkdir($dir, 0777, true);
    }
    $core = getenv('PANCHANG_CORE_DIR') ?: __DIR__ . '/../../../panchang-core';
    $commit = trim((string) shell_exec('git -C ' . escapeshellarg($core) . ' rev-parse HEAD'));
    if (preg_match('/^[0-9a-f]{40}$/', $commit) !== 1) {
        throw new RuntimeException("cannot resolve panchang-core commit in $core");
    }
    file_put_contents("compress.zlib://$dir/$name.json.gz", json_encode(['panchang_core_commit' => $commit, 'cases' => $cases], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR));
}
