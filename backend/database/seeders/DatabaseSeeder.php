<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->call([
            CatalogSeeder::class,       // makes, models, engines, categories
            PlatformSeeder::class,      // admin + platform settings
            PlanSeeder::class,          // subscription plans
        ]);

        // Demo stores, people and orders share a public password: never in production.
        if (app()->isProduction()) {
            return;
        }

        $this->call([
            StoreSeeder::class,         // stores, staff, fleet, drivers, donor cars, parts
            CustomerSeeder::class,      // customers, addresses, garages
            OrderSeeder::class,         // orders in every lifecycle state, via the real services
            OnboardingSeeder::class,    // subscriptions and join requests
        ]);
    }
}
