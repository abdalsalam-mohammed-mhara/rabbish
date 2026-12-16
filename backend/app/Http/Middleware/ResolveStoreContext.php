<?php

namespace App\Http\Middleware;

use App\Models\Store;
use App\Support\StoreContext;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Binds the authenticated staff/driver account's store to the request.
 * From here on every BelongsToStore model is automatically filtered by store_id.
 */
class ResolveStoreContext
{
    public function __construct(private readonly StoreContext $context) {}

    public function handle(Request $request, Closure $next): Response
    {
        $storeId = $request->user()?->storeId();
        if (! $storeId) {
            throw new \App\Exceptions\DomainRuleException(__('account.awaiting_approval'), 'awaiting_approval', 403);
        }

        $store = Store::findOrFail($storeId);
        abort_if($store->status === 'suspended', 403, 'Store is suspended. Contact the platform administrator.');
        abort_if($store->status === 'pending', 403, 'Store is awaiting approval.');

        $this->context->set($store->id);
        $request->attributes->set('store', $store);

        return $next($request);
    }
}
