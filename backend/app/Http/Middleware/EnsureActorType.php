<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Route group guard: `actor:store_staff` → only staff tokens may call /store/* etc.
 * Also blocks suspended accounts and tokens issued for a different app.
 */
class EnsureActorType
{
    public function handle(Request $request, Closure $next, string ...$types): Response
    {
        $user = $request->user();

        abort_unless($user && in_array($user->type->value, $types, true), 403, 'This app is not available for your account type.');
        abort_if($user->status === 'suspended', 403, 'Account suspended.');
        abort_unless($user->currentAccessToken()?->can('actor:'.$user->type->value) ?? true, 403);

        // Signed up with Google but has not verified a phone yet: nothing else works until they do.
        if (! $user->phone) {
            throw new \App\Exceptions\DomainRuleException(__('account.phone_required'), 'phone_required', 403);
        }

        return $next($request);
    }
}
