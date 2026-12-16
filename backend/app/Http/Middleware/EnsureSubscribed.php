<?php

namespace App\Http\Middleware;

use App\Exceptions\DomainRuleException;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Blocks growing the business (new parts, vehicles, drivers) once the subscription and its grace period ended.
 * Reading data and finishing orders already placed always stays possible.
 */
class EnsureSubscribed
{
    public function handle(Request $request, Closure $next): Response
    {
        if (! $request->attributes->get('store')?->subscriptionValid()) {
            throw new DomainRuleException(__('account.subscription_expired'), 'subscription_expired', 402);
        }

        return $next($request);
    }
}
