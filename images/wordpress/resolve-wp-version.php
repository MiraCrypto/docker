<?php
declare(strict_types=1);

/**
 * Resolves the latest official security/maintenance release within a pinned
 * WordPress X.Y release branch via api.wordpress.org/core/version-check/1.7/.
 */

if ($argc !== 2) {
    fwrite(STDERR, "Usage: resolve-wp-version.php <X.Y>\n");
    exit(2);
}

$branch = $argv[1];
if (preg_match('/^\d+\.\d+$/', $branch) !== 1) {
    fwrite(STDERR, "Expected pinned WordPress X.Y branch (e.g. 7.1 or 5.2), got: {$branch}\n");
    exit(2);
}

$url = sprintf(
    'https://api.wordpress.org/core/version-check/1.7/?version=%s',
    rawurlencode($branch)
);

$context = stream_context_create([
    'http' => [
        'timeout' => 30,
        'user_agent' => 'wordpress-image-builder/1.0',
    ],
]);

$raw = file_get_contents($url, false, $context);
if ($raw === false) {
    fwrite(STDERR, "Failed to query WordPress version API: {$url}\n");
    exit(1);
}

$decoded = json_decode($raw, true);
if (!is_array($decoded) || !isset($decoded['offers']) || !is_array($decoded['offers'])) {
    fwrite(STDERR, "Invalid version-check JSON payload from {$url}\n");
    exit(1);
}

$best = null;
foreach ($decoded['offers'] as $offer) {
    if (!is_array($offer) || !isset($offer['current']) || !is_string($offer['current'])) {
        continue;
    }
    $candidate = $offer['current'];
    if ($candidate !== $branch && strpos($candidate, $branch . '.') !== 0) {
        continue;
    }
    if ($best === null || version_compare($candidate, $best, '>')) {
        $best = $candidate;
    }
}

if ($best === null) {
    fwrite(STDERR, "No official WordPress release matched branch {$branch}\n");
    exit(1);
}

fwrite(STDOUT, $best . "\n");
