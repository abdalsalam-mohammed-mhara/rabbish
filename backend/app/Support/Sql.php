<?php

namespace App\Support;

use Illuminate\Support\Facades\DB;

/**
 * Small dialect helpers so reporting queries run on MySQL (production) and SQLite (tests, local demo).
 * Column names passed here are code constants, never user input.
 */
class Sql
{
    private static function sqlite(): bool
    {
        return DB::connection()->getDriverName() === 'sqlite';
    }

    /** Minutes between two datetime columns. */
    public static function minutesBetween(string $from, string $to): string
    {
        return self::sqlite()
            ? "((julianday($to) - julianday($from)) * 1440)"
            : "TIMESTAMPDIFF(MINUTE, $from, $to)";
    }

    /** 'YYYY-MM' bucket of a datetime column. */
    public static function yearMonth(string $col): string
    {
        return self::sqlite() ? "strftime('%Y-%m', $col)" : "DATE_FORMAT($col, '%Y-%m')";
    }
}
