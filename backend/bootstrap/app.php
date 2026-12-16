<?php

use App\Http\Middleware\EnsureActorType;
use App\Http\Middleware\EnsureStorePermission;
use App\Http\Middleware\ResolveStoreContext;
use App\Http\Middleware\SetLocale;
use App\Exceptions\DomainRuleException;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
        apiPrefix: 'api/v1',
    )
    ->withMiddleware(function (Middleware $middleware) {
        $middleware->api(append: [SetLocale::class]);
        $middleware->alias([
            'actor' => EnsureActorType::class,
            'store.scope' => ResolveStoreContext::class,
            'permission' => EnsureStorePermission::class,
            'subscribed' => \App\Http\Middleware\EnsureSubscribed::class,
        ]);
        // The store scope MUST be bound before route-model binding resolves {order}, {part}…
        // otherwise a staff member could load another store's record by id.
        $middleware->prependToPriorityList(
            before: \Illuminate\Routing\Middleware\SubstituteBindings::class,
            prepend: ResolveStoreContext::class,
        );
    })
    ->withExceptions(function (Exceptions $exceptions) {
        $exceptions->shouldRenderJsonWhen(fn (Request $r) => $r->is('api/*') || $r->expectsJson());
        $exceptions->render(function (DomainRuleException $e) {
            return response()->json(['message' => $e->getMessage(), 'code' => $e->ruleCode], $e->status);
        });
    })
    ->create();
