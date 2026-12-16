<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/** `permission:orders.manage` — role-based permission check for store staff. */
class EnsureStorePermission
{
    public function handle(Request $request, Closure $next, string $permission): Response
    {
        abort_unless($request->user()?->hasStorePermission($permission), 403, "Missing permission: {$permission}");

        return $next($request);
    }
}
