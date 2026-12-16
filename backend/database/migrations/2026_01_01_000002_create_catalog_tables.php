<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('makes', function (Blueprint $t) {
            $t->id();
            $t->string('name_ar');
            $t->string('name_en');
            $t->string('country', 40)->nullable();
            $t->string('logo_path')->nullable();
            $t->boolean('is_active')->default(true);
            $t->timestamps();
        });

        Schema::create('vehicle_models', function (Blueprint $t) {
            $t->id();
            $t->foreignId('make_id')->constrained()->cascadeOnDelete();
            $t->string('name_ar');
            $t->string('name_en');
            $t->string('body_type', 20)->nullable();
            $t->unsignedSmallInteger('year_from');
            $t->unsignedSmallInteger('year_to')->nullable();
            $t->timestamps();
        });

        Schema::create('engines', function (Blueprint $t) {
            $t->id();
            $t->foreignId('vehicle_model_id')->constrained()->cascadeOnDelete();
            $t->string('code', 30);
            $t->unsignedSmallInteger('displacement_cc')->nullable();
            $t->enum('fuel', ['petrol', 'diesel', 'hybrid', 'electric'])->default('petrol');
            $t->unsignedTinyInteger('cylinders')->nullable();
            $t->string('transmission', 20)->nullable();
            $t->timestamps();
        });

        Schema::create('categories', function (Blueprint $t) {
            $t->id();
            $t->foreignId('parent_id')->nullable()->constrained('categories')->nullOnDelete();
            $t->string('name_ar');
            $t->string('name_en');
            $t->string('icon', 40)->nullable();
            $t->unsignedSmallInteger('sort')->default(0);
            $t->boolean('is_active')->default(true);
            $t->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('categories');
        Schema::dropIfExists('engines');
        Schema::dropIfExists('vehicle_models');
        Schema::dropIfExists('makes');
    }
};
