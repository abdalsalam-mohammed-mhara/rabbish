<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('customer_addresses', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->string('label', 40);
            $t->string('city', 60);
            $t->string('district', 80)->nullable();
            $t->string('street')->nullable();
            $t->string('landmark')->nullable();
            $t->decimal('lat', 10, 7);
            $t->decimal('lng', 10, 7);
            $t->boolean('is_default')->default(false);
            $t->timestamps();
        });

        Schema::create('customer_vehicles', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->foreignId('vehicle_model_id')->constrained();
            $t->unsignedSmallInteger('year');
            $t->foreignId('engine_id')->nullable()->constrained()->nullOnDelete();
            $t->string('vin', 17)->nullable();
            $t->string('nickname', 40)->nullable();
            $t->boolean('is_default')->default(false);
            $t->timestamps();
        });

        Schema::create('donor_vehicles', function (Blueprint $t) {
            $t->id();
            $t->foreignId('store_id')->constrained()->cascadeOnDelete();
            $t->foreignId('vehicle_model_id')->constrained();
            $t->unsignedSmallInteger('year');
            $t->foreignId('engine_id')->nullable()->constrained()->nullOnDelete();
            $t->string('chassis_no', 30)->nullable()->index();
            $t->string('color', 30)->nullable();
            $t->unsignedInteger('mileage_km')->nullable();
            $t->string('origin', 40)->nullable();          // e.g. "Imported – USA auction"
            $t->text('damage_notes')->nullable();
            $t->date('acquired_at')->nullable();
            $t->json('photo_paths')->nullable();
            $t->timestamps();
        });

        Schema::create('parts', function (Blueprint $t) {
            $t->id();
            $t->foreignId('store_id')->constrained()->cascadeOnDelete();
            $t->foreignId('category_id')->constrained();
            $t->foreignId('donor_vehicle_id')->nullable()->constrained()->nullOnDelete();
            $t->string('sku', 40);
            $t->string('title_ar');
            $t->string('title_en');
            $t->text('description_ar')->nullable();
            $t->text('description_en')->nullable();
            $t->string('oem_number', 60)->nullable()->index();
            $t->enum('condition', ['like_new', 'excellent', 'good', 'fair', 'needs_inspection']);
            $t->enum('side', ['none', 'left', 'right', 'front', 'rear'])->default('none');
            $t->unsignedInteger('price');                 // dirhams
            $t->unsignedInteger('quantity_on_hand')->default(0);
            $t->unsignedInteger('quantity_reserved')->default(0);
            $t->unsignedInteger('low_stock_threshold')->default(1);
            $t->unsignedSmallInteger('warranty_days')->default(0);
            $t->unsignedInteger('weight_g')->nullable();
            $t->enum('status', ['draft', 'active', 'archived'])->default('active');
            $t->unsignedInteger('views')->default(0);
            $t->timestamps();
            $t->unique(['store_id', 'sku']);
            $t->index(['store_id', 'status']);
            $t->index(['status', 'category_id']);
            if (Schema::getConnection()->getDriverName() === 'mysql') {
                $t->fullText(['title_ar', 'title_en', 'oem_number']);
            }
        });

        Schema::create('part_images', function (Blueprint $t) {
            $t->id();
            $t->foreignId('part_id')->constrained()->cascadeOnDelete();
            $t->string('path');
            $t->unsignedTinyInteger('sort')->default(0);
            $t->timestamps();
        });

        Schema::create('part_compatibilities', function (Blueprint $t) {
            $t->id();
            $t->foreignId('part_id')->constrained()->cascadeOnDelete();
            $t->foreignId('vehicle_model_id')->constrained()->cascadeOnDelete();
            $t->unsignedSmallInteger('year_from');
            $t->unsignedSmallInteger('year_to');
            $t->foreignId('engine_id')->nullable()->constrained()->nullOnDelete();
            $t->timestamps();
            $t->index(['vehicle_model_id', 'year_from', 'year_to']);
        });

        Schema::create('stock_movements', function (Blueprint $t) {
            $t->id();
            $t->foreignId('store_id')->constrained()->cascadeOnDelete();
            $t->foreignId('part_id')->constrained()->cascadeOnDelete();
            $t->enum('type', ['intake', 'adjustment', 'reserve', 'release', 'sale', 'return', 'write_off']);
            $t->integer('quantity');
            $t->unsignedInteger('on_hand_after');
            $t->unsignedInteger('reserved_after');
            $t->nullableMorphs('reference');
            $t->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $t->string('note')->nullable();
            $t->timestamp('created_at')->useCurrent();
            $t->index(['part_id', 'created_at']);
        });
    }

    public function down(): void
    {
        foreach (['stock_movements', 'part_compatibilities', 'part_images', 'parts',
            'donor_vehicles', 'customer_vehicles', 'customer_addresses'] as $table) {
            Schema::dropIfExists($table);
        }
    }
};
