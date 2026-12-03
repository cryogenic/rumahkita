<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('households', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->foreignId('created_by')->constrained('users')->cascadeOnDelete();
            $table->string('currency', 3)->default('MYR');
            $table->string('timezone')->default('Asia/Kuala_Lumpur');
            $table->timestamps();
        });

        Schema::create('household_members', function (Blueprint $table) {
            $table->id();
            $table->foreignId('household_id')->constrained()->cascadeOnDelete();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            // owner, admin, adult_member, member, viewer
            $table->string('role', 20)->default('member');
            // active, invited, left, removed
            $table->string('status', 20)->default('active');
            $table->string('nickname')->nullable();
            $table->timestamp('joined_at')->nullable();
            $table->timestamps();

            $table->unique(['household_id', 'user_id']);
            $table->index(['user_id', 'status']);
        });

        Schema::create('subscription_plans', function (Blueprint $table) {
            $table->id();
            $table->string('code', 30)->unique(); // free, premium_monthly, premium_yearly
            $table->string('name');
            $table->unsignedInteger('max_active_members')->nullable(); // null = unlimited
            $table->unsignedInteger('price_sen')->default(0); // harga dalam sen
            $table->string('interval', 20)->nullable(); // month, year
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        Schema::create('household_subscriptions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('household_id')->constrained()->cascadeOnDelete();
            $table->foreignId('plan_id')->constrained('subscription_plans');
            // trialing, active, expired, cancelled
            $table->string('status', 20)->default('active');
            $table->timestamp('starts_at')->nullable();
            $table->timestamp('ends_at')->nullable();
            $table->timestamps();

            $table->index(['household_id', 'status']);
        });

        Schema::create('household_invitations', function (Blueprint $table) {
            $table->id();
            $table->foreignId('household_id')->constrained()->cascadeOnDelete();
            $table->foreignId('invited_by')->constrained('users')->cascadeOnDelete();
            $table->string('token_hash', 64)->unique();
            $table->string('role', 20)->default('member');
            $table->string('email')->nullable();
            // pending, accepted, revoked, expired
            $table->string('status', 20)->default('pending');
            $table->timestamp('expires_at');
            $table->timestamp('accepted_at')->nullable();
            $table->timestamps();

            $table->index(['household_id', 'status']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('household_invitations');
        Schema::dropIfExists('household_subscriptions');
        Schema::dropIfExists('subscription_plans');
        Schema::dropIfExists('household_members');
        Schema::dropIfExists('households');
    }
};
