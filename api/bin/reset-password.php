<?php

declare(strict_types=1);

require_once __DIR__ . '/../vendor/autoload.php';

Dotenv\Dotenv::createImmutable(__DIR__ . '/..')->safeLoad();

$mode = $argv[1] ?? '';

if (!in_array($mode, ['--list', '--reset'], true)) {
    fwrite(STDERR, "Usage: php reset-password.php --list | --reset <super-admin-id>\n");
    exit(2);
}

$host = $_ENV['DB_HOST'] ?? 'localhost';
$port = $_ENV['DB_PORT'] ?? '3306';
$database = $_ENV['DB_NAME'] ?? 'rondo';
$username = $_ENV['DB_USER'] ?? 'root';
$dbPassword = $_ENV['DB_PASS'] ?? '';
$charset = $_ENV['DB_CHARSET'] ?? 'utf8mb4';

try {
    $pdo = new PDO(
        "mysql:host={$host};port={$port};dbname={$database};charset={$charset}",
        $username,
        $dbPassword,
        [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        ]
    );

    if ($mode === '--list') {
        $admins = $pdo->query(
            "SELECT id, name, status FROM admin_users WHERE role = 'super_admin' ORDER BY id"
        )->fetchAll();

        if ($admins === []) {
            fwrite(STDERR, "No super-admin accounts found.\n");
            exit(1);
        }

        echo "ID\tName\tStatus\n";
        foreach ($admins as $admin) {
            printf("%s\t%s\t%s\n", $admin['id'], $admin['name'], $admin['status']);
        }
        exit(0);
    }

    $adminId = $argv[2] ?? '';
    if (!ctype_digit($adminId)) {
        fwrite(STDERR, "A numeric super-admin ID is required.\n");
        exit(2);
    }

    $newPassword = getenv('RONDO_SUPER_ADMIN_PASSWORD');
    if ($newPassword === false || $newPassword === '') {
        fwrite(STDERR, "Password must be provided through the secure local reset prompt.\n");
        exit(2);
    }

    $minimumLength = max(8, (int) ($_ENV['AUTH_PASSWORD_MIN_LENGTH'] ?? 8));
    $passwordLength = function_exists('mb_strlen')
        ? mb_strlen($newPassword, 'UTF-8')
        : strlen($newPassword);

    if ($passwordLength < $minimumLength) {
        fwrite(STDERR, "Password must be at least {$minimumLength} characters long.\n");
        exit(2);
    }

    $pdo->beginTransaction();

    $lookup = $pdo->prepare(
        "SELECT id FROM admin_users WHERE id = ? AND role = 'super_admin' AND status = 'active' FOR UPDATE"
    );
    $lookup->execute([(int) $adminId]);

    if ($lookup->fetchColumn() === false) {
        throw new RuntimeException("Active super-admin ID {$adminId} was not found.");
    }

    $passwordHash = password_hash($newPassword, PASSWORD_DEFAULT);
    $update = $pdo->prepare(
        "UPDATE admin_users
         SET password_hash = ?,
             failed_login_attempts = 0,
             locked_until = NULL,
             password_changed_at = NOW()
         WHERE id = ? AND role = 'super_admin' AND status = 'active'"
    );
    $update->execute([
        $passwordHash,
        (int) $adminId,
    ]);

    if ($update->rowCount() !== 1) {
        throw new RuntimeException('Password update did not affect exactly one account.');
    }

    $verify = $pdo->prepare(
        "SELECT password_hash FROM admin_users WHERE id = ? AND role = 'super_admin' AND status = 'active'"
    );
    $verify->execute([(int) $adminId]);
    $storedHash = $verify->fetchColumn();

    if (!is_string($storedHash) || !password_verify($newPassword, $storedHash)) {
        throw new RuntimeException('Stored password verification failed.');
    }

    $pdo->commit();
    echo "Password updated for active super-admin ID {$adminId}.\n";
} catch (Throwable $exception) {
    if (isset($pdo) && $pdo->inTransaction()) {
        $pdo->rollBack();
    }

    fwrite(STDERR, "Password reset failed: {$exception->getMessage()}\n");
    exit(1);
} finally {
    unset($newPassword, $dbPassword);
}
