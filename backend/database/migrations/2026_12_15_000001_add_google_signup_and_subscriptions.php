<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Self-registration with Google + phone code, admin-reviewed applications for store owners and drivers,
 * and the subscriptions the admin grants on approval.
 */
return new class extends Migration
{
    public function up(): void
    {
        // The same person may shop in the customer app and own a store: identity is unique per app, not globally.
        Schema::table('users', function (Blueprint $t) {
            $t->dropUnique(['phone']);
            $t->dropUnique(['email']);
        });
        Schema::table('users', function (Blueprint $t) {
            $t->string('phone', 20)->nullable()->change();       // filled once the code is verified
            $t->string('google_id', 64)->nullable()->after('email');
            $t->unique(['type', 'phone']);
            $t->unique(['type', 'email']);
            $t->unique(['type', 'google_id']);
        });

        Schema::create('subscription_plans', function (Blueprint $t) {
            $t->id();
            $t->enum('audience', ['store', 'driver'])->index();
            $t->string('name_ar', 80);
            $t->string('name_en', 80);
            $t->string('description_ar')->nullable();
            $t->string('description_en')->nullable();
            $t->unsignedInteger('price')->default(0);            // dirhams
            $t->unsignedSmallInteger('duration_days')->default(30);
            $t->unsignedInteger('max_parts')->nullable();        // null = unlimited (stores only)
            $t->unsignedInteger('max_drivers')->nullable();
            $t->boolean('is_active')->default(true);
            $t->unsignedSmallInteger('sort')->default(0);
            $t->timestamps();
        });

        Schema::create('subscriptions', function (Blueprint $t) {
            $t->id();
            $t->foreignId('plan_id')->constrained('subscription_plans')->restrictOnDelete();
            $t->foreignId('store_id')->nullable()->constrained()->cascadeOnDelete();
            $t->foreignId('driver_id')->nullable()->constrained()->cascadeOnDelete();
            $t->timestamp('starts_at');
            $t->timestamp('ends_at')->index();
            $t->enum('status', ['active', 'expired', 'cancelled'])->default('active')->index();
            $t->unsignedInteger('amount_paid')->default(0);      // dirhams actually received
            $t->enum('payment_method', ['cash', 'bank_transfer', 'wallet', 'free'])->default('cash');
            $t->string('payment_reference', 80)->nullable();
            $t->string('note')->nullable();
            $t->unsignedSmallInteger('last_reminder_days')->nullable();
            $t->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $t->timestamps();
        });

        // Denormalised end of the paid period. NULL = not subscription-managed (created directly by the admin/store).
        Schema::table('stores', fn (Blueprint $t) => $t->timestamp('subscription_ends_at')->nullable()->index());
        Schema::table('drivers', fn (Blueprint $t) => $t->timestamp('subscription_ends_at')->nullable());

        Schema::create('account_applications', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->enum('kind', ['store', 'driver'])->index();
            $t->enum('status', ['pending', 'contacted', 'approved', 'rejected'])->default('pending')->index();
            $t->json('data');
            $t->json('documents')->nullable();                   // private storage keys, admin only
            $t->foreignId('plan_id')->nullable()->constrained('subscription_plans')->nullOnDelete();
            $t->foreignId('store_id')->nullable()->constrained()->nullOnDelete();
            $t->text('admin_note')->nullable();
            $t->string('rejection_reason')->nullable();
            $t->timestamp('contacted_at')->nullable();
            $t->timestamp('reviewed_at')->nullable();
            $t->foreignId('reviewed_by')->nullable()->constrained('users')->nullOnDelete();
            $t->timestamps();
            $t->index(['user_id', 'status']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('account_applications');
        Schema::table('drivers', fn (Blueprint $t) => $t->dropColumn('subscription_ends_at'));
        Schema::table('stores', function (Blueprint $t) {
            $t->dropIndex(['subscription_ends_at']);
            $t->dropColumn('subscription_ends_at');
        });
        Schema::dropIfExists('subscriptions');
        Schema::dropIfExists('subscription_plans');
        Schema::table('users', function (Blueprint $t) {
            $t->dropUnique(['type', 'phone']);
            $t->dropUnique(['type', 'email']);
            $t->dropUnique(['type', 'google_id']);
            $t->dropColumn('google_id');
            $t->unique('phone');
            $t->unique('email');
        });
    }
};
