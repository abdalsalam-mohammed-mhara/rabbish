<?php

namespace App\Http\Controllers;

use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Http\JsonResponse;

abstract class Controller
{
    protected function ok(mixed $data, array $meta = [], int $status = 200): JsonResponse
    {
        if ($data instanceof LengthAwarePaginator) {
            $meta += ['page' => $data->currentPage(), 'per_page' => $data->perPage(), 'total' => $data->total(), 'last_page' => $data->lastPage()];
            $data = $data->items();
        }

        return response()->json(['data' => $data] + ($meta ? ['meta' => $meta] : []), $status);
    }

    protected function perPage(): int
    {
        return min(100, max(1, (int) request('per_page', 20)));
    }
}
