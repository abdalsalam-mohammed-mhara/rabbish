<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('stores', function (Blueprint $t) {
            $t->id();
            $t->foreignId('owner_user_id')->nullable()->constrained('users')->nullOnDelete();
            $t->string('name_ar');
            $t->string('name_en');
            $t->string('slug')->unique();
            $t->string('phone', 20);
            $t->string('city', 60);
            $t->string('address')->nullable();
            $t->decimal('lat', 10, 7)->nullable();
            $t->decimal('lng', 10, 7)->nullable();
            $t->string('logo_path')->nullable();
            $t->string('commercial_reg_no', 40)->nullable();
            $t->enum('status', ['pending', 'active', 'suspended'])->default('pending')->index();
            $t->unsignedSmallInteger('commission_rate_bp')->default(500);
            $t->unsignedInteger('delivery_base_fee')->default(10000);
            $t->unsignedInteger('delivery_per_km_fee')->default(1000);
            $t->unsignedSmallInteger('cancellation_window_min')->default(15);
            $t->boolean('requires_delivery_photo')->default(false);
            $t->json('opening_hours')->nullable();
            $t->timestamp('approved_at')->nullable();
            $t->string('suspension_reason')->nullable();
            $t->timestamps();
        });

        Schema::create('store_staff', function (Blueprint $t) {
            $t->id();
            $t->foreignId('store_id')->constrained()->cascadeOnDelete();
            $t->foreignId('user_id')->unique()->constrained()->cascadeOnDelete();
            $t->enum('role', ['owner', 'manager', 'inventory', 'sales']);
            $t->timestamps();
        });

        Schema::create('fleet_vehicles', function (Blueprint $t) {
            $t->id();
            $t->foreignId('store_id')->constrained()->cascadeOnDelete();
            $t->string('plate_no', 20);
            $t->enum('type', ['motorcycle', 'car', 'pickup', 'van', 'truck']);
            $t->string('make', 40);
            $t->string('model', 40);
            $t->unsignedSmallInteger('year')->nullable();
            $t->string('color', 20)->nullable();
            $t->date('registration_expiry')->nullable();
            $t->date('insurance_expiry')->nullable();
            $t->unsignedInteger('odometer_km')->default(0);
            $t->unsignedInteger('max_load_kg')->nullable();
            $t->enum('status', ['available', 'in_use', 'maintenance', 'out_of_service'])->default('available');
            $t->timestamps();
            $t->unique(['store_id', 'plate_no']);
        });

        Schema::create('drivers', function (Blueprint $t) {
            $t->id();
            $t->foreignId('store_id')->constrained()->cascadeOnDelete();
            $t->foreignId('user_id')->unique()->constrained()->cascadeOnDelete();
            $t->string('license_no', 30)->nullable();
            $t->date('license_expiry')->nullable();
            $t->enum('status', ['off_duty', 'available', 'on_delivery', 'suspended'])->default('off_duty')->index();
            $t->foreignId('current_vehicle_id')->nullable()->constrained('fleet_vehicles')->nullOnDelete();
            $t->decimal('last_lat', 10, 7)->nullable();
            $t->decimal('last_lng', 10, 7)->nullable();
            $t->timestamp('last_seen_at')->nullable();
            $t->timestamps();
        });

        Schema::create('vehicle_assignments', function (Blueprint $t) {
            $t->id();
            $t->foreignId('store_id')->constrained()->cascadeOnDelete();
            $t->foreignId('driver_id')->constrained()->cascadeOnDelete();
            $t->foreignId('fleet_vehicle_id')->constrained()->cascadeOnDelete();
            $t->foreignId('assigned_by')->nullable()->constrained('users')->nullOnDelete();
            $t->timestamp('assigned_at');
            $t->timestamp('released_at')->nullable();
            $t->timestamps();
        });

        Schema::create('driver_shifts', function (Blueprint $t) {
            $t->id();
            $t->foreignId('store_id')->constrained()->cascadeOnDelete();
            $t->foreignId('driver_id')->constrained()->cascadeOnDelete();
            $t->foreignId('fleet_vehicle_id')->nullable()->constrained()->nullOnDelete();
            $t->timestamp('started_at');
            $t->timestamp('ended_at')->nullable();
            $t->timestamps();
        });

        Schema::create('vehicle_inspections', function (Blueprint $t) {
            $t->id();
            $t->foreignId('store_id')->constrained()->cascadeOnDelete();
            $t->foreignId('fleet_vehicle_id')->constrained()->cascadeOnDelete();
            $t->foreignId('driver_id')->constrained()->cascadeOnDelete();
            $t->enum('phase', ['pre_shift', 'post_shift']);
            $t->unsignedInteger('odometer_km')->nullable();
            $t->unsignedTinyInteger('fuel_level')->nullable(); // percent
            $t->json('checklist')->nullable();                // {tyres:ok, lights:ok, …}
            $t->text('notes')->nullable();
            $t->json('photo_paths')->nullable();
            $t->timestamps();
        });

        Schema::create('vehicle_issues', function (Blueprint $t) {
            $t->id();
            $t->foreignId('store_id')->constrained()->cascadeOnDelete();
            $t->foreignId('fleet_vehicle_id')->constrained()->cascadeOnDelete();
            $t->foreignId('driver_id')->nullable()->constrained()->nullOnDelete();
            $t->enum('kind', ['mechanical', 'fuel', 'tyre', 'accident', 'electrical', 'other']);
            $t->enum('severity', ['low', 'medium', 'high'])->default('medium');
            $t->text('description');
            $t->json('photo_paths')->nullable();
            $t->enum('status', ['open', 'acknowledged', 'resolved'])->default('open');
            $t->timestamp('resolved_at')->nullable();
            $t->timestamps();
        });

        Schema::create('announcements', function (Blueprint $t) {
            $t->id();
            $t->foreignId('store_id')->constrained()->cascadeOnDelete();
            $t->foreignId('author_user_id')->constrained('users')->cascadeOnDelete();
            $t->string('title');
            $t->text('body');
            $t->timestamps();
        });
    }

    public function down(): void
    {
        foreach (['announcements', 'vehicle_issues', 'vehicle_inspections', 'driver_shifts',
            'vehicle_assignments', 'drivers', 'fleet_vehicles', 'store_staff', 'stores'] as $table) {
            Schema::dropIfExists($table);
        }
    }
};
