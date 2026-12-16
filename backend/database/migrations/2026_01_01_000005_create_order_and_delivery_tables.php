<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('checkouts', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained();
            $t->foreignId('address_id')->nullable()->constrained('customer_addresses')->nullOnDelete();
            $t->enum('payment_method', ['cash_on_delivery', 'card', 'wallet']);
            $t->unsignedInteger('subtotal');
            $t->unsignedInteger('delivery_total');
            $t->unsignedInteger('grand_total');
            $t->timestamps();
        });

        Schema::create('orders', function (Blueprint $t) {
            $t->id();
            $t->string('number', 20)->unique();
            $t->foreignId('checkout_id')->constrained();
            $t->foreignId('store_id')->constrained();
            $t->foreignId('customer_id')->constrained('users');
            $t->json('address');                                   // snapshot
            $t->enum('status', [
                'pending', 'accepted', 'rejected', 'preparing', 'ready_for_delivery',
                'out_for_delivery', 'delivered', 'completed', 'cancelled', 'returned',
            ])->default('pending');
            $t->enum('payment_method', ['cash_on_delivery', 'card', 'wallet']);
            $t->enum('payment_status', ['unpaid', 'paid', 'refunded'])->default('unpaid');
            $t->unsignedInteger('subtotal');
            $t->unsignedInteger('delivery_fee');
            $t->decimal('delivery_distance_km', 6, 2)->nullable();
            $t->unsignedInteger('commission_amount')->default(0);
            $t->unsignedInteger('total');
            $t->text('customer_note')->nullable();
            $t->string('reject_reason')->nullable();
            $t->string('cancel_reason')->nullable();
            $t->foreignId('cancelled_by')->nullable()->constrained('users')->nullOnDelete();
            $t->timestamp('reservation_expires_at')->nullable();
            $t->timestamp('placed_at');
            $t->timestamp('accepted_at')->nullable();
            $t->timestamp('ready_at')->nullable();
            $t->timestamp('delivered_at')->nullable();
            $t->timestamp('completed_at')->nullable();
            $t->timestamp('cancelled_at')->nullable();
            $t->timestamps();
            $t->index(['store_id', 'status']);
            $t->index(['customer_id', 'placed_at']);
        });

        Schema::create('order_items', function (Blueprint $t) {
            $t->id();
            $t->foreignId('order_id')->constrained()->cascadeOnDelete();
            $t->foreignId('part_id')->constrained();
            $t->string('title_ar');
            $t->string('title_en');
            $t->string('oem_number', 60)->nullable();
            $t->string('condition', 20);
            $t->unsignedInteger('unit_price');
            $t->unsignedInteger('quantity');
            $t->unsignedInteger('line_total');
            $t->timestamps();
        });

        Schema::create('order_status_history', function (Blueprint $t) {
            $t->id();
            $t->foreignId('order_id')->constrained()->cascadeOnDelete();
            $t->string('from_status', 30)->nullable();
            $t->string('to_status', 30);
            $t->foreignId('actor_user_id')->nullable()->constrained('users')->nullOnDelete();
            $t->string('note')->nullable();
            $t->timestamp('created_at')->useCurrent();
        });

        Schema::create('deliveries', function (Blueprint $t) {
            $t->id();
            $t->foreignId('store_id')->constrained();
            $t->foreignId('order_id')->unique()->constrained()->cascadeOnDelete();
            $t->foreignId('driver_id')->constrained();
            $t->foreignId('fleet_vehicle_id')->constrained();
            $t->enum('status', [
                'assigned', 'acknowledged', 'preparing', 'picked_up', 'on_the_way', 'delivered', 'failed', 'cancelled',
            ])->default('assigned');
            $t->text('confirmation_code');                  // encrypted at rest (Laravel 'encrypted' cast)
            $t->foreignId('assigned_by')->constrained('users');
            $t->unsignedTinyInteger('attempts')->default(1);
            $t->timestamp('assigned_at');
            $t->timestamp('acknowledged_at')->nullable();
            $t->timestamp('picked_up_at')->nullable();
            $t->timestamp('delivered_at')->nullable();
            $t->timestamp('failed_at')->nullable();
            $t->string('failed_reason', 40)->nullable();
            $t->string('proof_photo_path')->nullable();
            $t->text('notes')->nullable();
            $t->unsignedInteger('cash_collected')->nullable();
            $t->timestamps();
            $t->index(['driver_id', 'status']);
            $t->index(['store_id', 'status']);
        });

        Schema::create('delivery_events', function (Blueprint $t) {
            $t->id();
            $t->foreignId('delivery_id')->constrained()->cascadeOnDelete();
            $t->string('status', 20);
            $t->decimal('lat', 10, 7)->nullable();
            $t->decimal('lng', 10, 7)->nullable();
            $t->string('note')->nullable();
            $t->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $t->timestamp('created_at')->useCurrent();
        });

        Schema::create('location_pings', function (Blueprint $t) {
            $t->id();
            $t->foreignId('store_id')->constrained()->cascadeOnDelete();
            $t->foreignId('driver_id')->constrained()->cascadeOnDelete();
            $t->foreignId('delivery_id')->nullable()->constrained()->nullOnDelete();
            $t->decimal('lat', 10, 7);
            $t->decimal('lng', 10, 7);
            $t->decimal('speed_kmh', 5, 1)->nullable();
            $t->unsignedSmallInteger('heading')->nullable();
            $t->timestamp('recorded_at');
            $t->index(['delivery_id', 'recorded_at']);
        });

        Schema::create('payments', function (Blueprint $t) {
            $t->id();
            $t->foreignId('store_id')->constrained();
            $t->foreignId('order_id')->constrained()->cascadeOnDelete();
            $t->enum('method', ['cash_on_delivery', 'card', 'wallet']);
            $t->unsignedInteger('amount');
            $t->enum('status', ['pending', 'collected', 'settled', 'refunded'])->default('pending');
            $t->foreignId('collected_by_driver_id')->nullable()->constrained('drivers')->nullOnDelete();
            $t->timestamp('collected_at')->nullable();
            $t->timestamp('settled_at')->nullable();
            $t->string('reference')->nullable();
            $t->timestamps();
        });

        Schema::create('support_tickets', function (Blueprint $t) {
            $t->id();
            $t->foreignId('customer_id')->constrained('users');
            $t->foreignId('store_id')->nullable()->constrained()->nullOnDelete();
            $t->foreignId('order_id')->nullable()->constrained()->nullOnDelete();
            $t->foreignId('part_id')->nullable()->constrained()->nullOnDelete();
            $t->enum('kind', ['inquiry', 'order_problem', 'general']);
            $t->string('subject');
            $t->enum('status', ['open', 'answered', 'closed'])->default('open');
            $t->timestamps();
        });

        Schema::create('ticket_messages', function (Blueprint $t) {
            $t->id();
            $t->foreignId('support_ticket_id')->constrained()->cascadeOnDelete();
            $t->foreignId('sender_user_id')->constrained('users');
            $t->text('body');
            $t->json('attachments')->nullable();
            $t->timestamps();
        });
    }

    public function down(): void
    {
        foreach (['ticket_messages', 'support_tickets', 'payments', 'location_pings', 'delivery_events',
            'deliveries', 'order_status_history', 'order_items', 'orders', 'checkouts'] as $table) {
            Schema::dropIfExists($table);
        }
    }
};
